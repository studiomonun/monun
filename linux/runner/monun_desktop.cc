#include "monun_desktop.h"

#include <errno.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

#include <cstring>
#include <initializer_list>
#include <vector>

#include <gio/gio.h>
#include <glib/gstdio.h>
#include <gst/gst.h>

namespace {

struct Desktop {
  GWeakRef window;
  GstElement* player = nullptr;
  gchar* audio_path = nullptr;
  guint bus_watch = 0;
  bool dialog_open = false;

  explicit Desktop(GtkWindow* parent) {
    g_weak_ref_init(&window, G_OBJECT(parent));
  }

  void Stop() {
    if (bus_watch != 0) {
      g_source_remove(bus_watch);
      bus_watch = 0;
    }
    if (player != nullptr) {
      gst_element_set_state(player, GST_STATE_NULL);
      gst_object_unref(player);
      player = nullptr;
    }
    if (audio_path != nullptr) {
      g_unlink(audio_path);
      g_clear_pointer(&audio_path, g_free);
    }
  }

  ~Desktop() {
    Stop();
    g_weak_ref_clear(&window);
  }
};

void Error(FlMethodCall* call, const char* code, const char* message) {
  fl_method_call_respond_error(call, code, message, nullptr, nullptr);
}

void Success(FlMethodCall* call, FlValue* value = nullptr) {
  fl_method_call_respond_success(call, value, nullptr);
}

void Bool(FlMethodCall* call, bool value) {
  g_autoptr(FlValue) result = fl_value_new_bool(value);
  Success(call, result);
}

void Bytes(FlMethodCall* call, const uint8_t* bytes, size_t length) {
  g_autoptr(FlValue) result = fl_value_new_uint8_list(bytes, length);
  Success(call, result);
}

bool Eq(const char* a, const char* b) { return g_strcmp0(a, b) == 0; }

gboolean AudioBus(GstBus*, GstMessage* message, gpointer data) {
  auto* desktop = static_cast<Desktop*>(data);
  if (GST_MESSAGE_TYPE(message) == GST_MESSAGE_ERROR ||
      GST_MESSAGE_TYPE(message) == GST_MESSAGE_EOS) {
    if (GST_MESSAGE_TYPE(message) == GST_MESSAGE_ERROR) {
      GError* error = nullptr;
      gchar* diagnostic = nullptr;
      gst_message_parse_error(message, &error, &diagnostic);
      g_warning("MONUN audio: %s", error ? error->message : "playback error");
      g_clear_error(&error);
      g_free(diagnostic);
    }
    desktop->bus_watch = 0;
    desktop->Stop();
    return G_SOURCE_REMOVE;
  }
  return G_SOURCE_CONTINUE;
}

bool WriteAll(int fd, const uint8_t* data, size_t size) {
  while (size != 0) {
    ssize_t n = write(fd, data, size);
    if (n < 0 && errno == EINTR) continue;
    if (n <= 0) return false;
    data += n;
    size -= static_cast<size_t>(n);
  }
  return true;
}

void Play(Desktop* desktop, FlMethodCall* call, const uint8_t* data,
          size_t size) {
  desktop->Stop();
  g_autoptr(GError) error = nullptr;
  if (!gst_init_check(nullptr, nullptr, &error)) {
    Error(call, "audio", "GStreamer initialization failed");
    return;
  }
  int fd = g_file_open_tmp("monun-audio-XXXXXX", &desktop->audio_path, &error);
  if (fd < 0) {
    Error(call, "audio", "Unable to create temporary audio file");
    desktop->Stop();
    return;
  }
  bool written = WriteAll(fd, data, size);
  if (close(fd) != 0) written = false;
  if (!written) {
    Error(call, "audio", "Unable to write temporary audio file");
    desktop->Stop();
    return;
  }
  g_autofree gchar* uri = g_filename_to_uri(desktop->audio_path, nullptr, &error);
  desktop->player = gst_element_factory_make("playbin", nullptr);
  if (!uri || !desktop->player) {
    Error(call, "audio", "GStreamer playbin is unavailable");
    desktop->Stop();
    return;
  }
  g_object_set(desktop->player, "uri", uri, nullptr);
  GstBus* bus = gst_element_get_bus(desktop->player);
  desktop->bus_watch = gst_bus_add_watch(bus, AudioBus, desktop);
  gst_object_unref(bus);
  if (gst_element_set_state(desktop->player, GST_STATE_PLAYING) ==
      GST_STATE_CHANGE_FAILURE) {
    Error(call, "audio", "Playback failed");
    desktop->Stop();
    return;
  }
  Success(call);
}

void Jpeg(FlMethodCall* call, const uint8_t* data, size_t size) {
  g_autoptr(GError) error = nullptr;
  g_autoptr(GdkPixbufLoader) loader = gdk_pixbuf_loader_new_with_type("png", &error);
  if (!loader || !gdk_pixbuf_loader_write(loader, data, size, &error) ||
      !gdk_pixbuf_loader_close(loader, &error)) {
    Error(call, "jpeg", "PNG decoding failed");
    return;
  }
  GdkPixbuf* image = gdk_pixbuf_loader_get_pixbuf(loader);
  g_autofree gchar* output = nullptr;
  gsize length = 0;
  if (!image || !gdk_pixbuf_save_to_buffer(image, &output, &length, "jpeg",
                                          &error, "quality", "96", nullptr)) {
    Error(call, "jpeg", "JPEG encoding failed");
    return;
  }
  Bytes(call, reinterpret_cast<const uint8_t*>(output), length);
}

bool IsInput(const char* method) {
  return Eq(method, "project") || Eq(method, "picture") || Eq(method, "font");
}

bool IsOutput(const char* method) {
  const char* permitted[] = {"mid", "wav", "pdf", "jpg", "png",
                             "svg", "hwpx", "monun", "zip", "eml"};
  for (const char* ext : permitted) {
    if (Eq(method, ext)) return true;
  }
  return false;
}

void ReadFile(FlMethodCall* call, const char* method, const char* path) {
  // A selected regular file may be linked by the user's file manager; reject
  // devices, FIFOs and oversized files before allocating or reading.
  const size_t limit = Eq(method, "project") ? 67108864 :
                       Eq(method, "font") ? 16777216 : 8388608;
  int fd = g_open(path, O_RDONLY | O_CLOEXEC | O_NONBLOCK, 0);
  if (fd < 0) {
    Error(call, "read", "Cannot open file");
    return;
  }
  struct stat st {};
  if (fstat(fd, &st) != 0 || !S_ISREG(st.st_mode) || st.st_size < 1 ||
      static_cast<uint64_t>(st.st_size) > limit) {
    close(fd);
    Error(call, "size", "Invalid file type or size");
    return;
  }
  std::vector<uint8_t> data(static_cast<size_t>(st.st_size));
  size_t offset = 0;
  while (offset < data.size()) {
    ssize_t n = read(fd, data.data() + offset, data.size() - offset);
    if (n < 0 && errno == EINTR) continue;
    if (n <= 0) break;
    offset += static_cast<size_t>(n);
  }
  close(fd);
  if (offset != data.size()) {
    Error(call, "read", "Cannot read complete file");
    return;
  }
  Bytes(call, data.data(), data.size());
}

void FileDialog(Desktop* desktop, FlMethodCall* call, const char* method,
                const uint8_t* bytes, size_t size) {
  if (desktop->dialog_open) {
    Error(call, "dialog", "A file dialog is already open");
    return;
  }
  g_autoptr(GObject) parent = static_cast<GObject*>(g_weak_ref_get(&desktop->window));
  if (!parent) {
    Error(call, "dialog", "Window unavailable");
    return;
  }
  bool reading = IsInput(method);
  const char* ext = reading ? "monun" : method;
  g_autoptr(GtkFileChooserNative) dialog = gtk_file_chooser_native_new(
      reading ? "Open file" : "Save MONUN file", GTK_WINDOW(parent),
      reading ? GTK_FILE_CHOOSER_ACTION_OPEN : GTK_FILE_CHOOSER_ACTION_SAVE,
      reading ? "_Open" : "_Save", "_Cancel");
  GtkFileChooser* chooser = GTK_FILE_CHOOSER(dialog);
  gtk_file_chooser_set_local_only(chooser, TRUE);
  gtk_file_chooser_set_select_multiple(chooser, FALSE);
  GtkFileFilter* filter = gtk_file_filter_new();
  if (Eq(method, "font")) {
    gtk_file_filter_set_name(filter, "Font files");
    for (const char* pattern : {"*.ttf", "*.otf", "*.TTF", "*.OTF"})
      gtk_file_filter_add_pattern(filter, pattern);
  } else if (Eq(method, "picture")) {
    gtk_file_filter_set_name(filter, "PNG and JPEG images");
    for (const char* pattern : {"*.png", "*.jpg", "*.jpeg", "*.PNG", "*.JPG", "*.JPEG"})
      gtk_file_filter_add_pattern(filter, pattern);
  } else {
    g_autofree gchar* pattern = g_strdup_printf("*.%s", ext);
    gtk_file_filter_set_name(filter, pattern);
    gtk_file_filter_add_pattern(filter, pattern);
  }
  gtk_file_chooser_add_filter(chooser, filter);
  if (!reading) {
    g_autofree gchar* filename = g_strdup_printf("MONUN.%s", ext);
    gtk_file_chooser_set_current_name(chooser, filename);
    gtk_file_chooser_set_do_overwrite_confirmation(chooser, TRUE);
  }
  desktop->dialog_open = true;
  gint response = gtk_native_dialog_run(GTK_NATIVE_DIALOG(dialog));
  desktop->dialog_open = false;
  if (response != GTK_RESPONSE_ACCEPT) {
    if (reading) Success(call); else Bool(call, false);
    return;
  }
  g_autofree gchar* path = gtk_file_chooser_get_filename(chooser);
  if (!path) {
    Error(call, "dialog", "No local file selected");
    return;
  }
  if (reading) {
    ReadFile(call, method, path);
    return;
  }
  if (size > G_MAXSSIZE) {
    Error(call, "size", "Output is too large");
    return;
  }
  g_autoptr(GFile) file = g_file_new_for_path(path);
  g_autoptr(GError) error = nullptr;
  auto flags = static_cast<GFileCreateFlags>(
      G_FILE_CREATE_PRIVATE | G_FILE_CREATE_REPLACE_DESTINATION);
  if (!g_file_replace_contents(file, reinterpret_cast<const char*>(bytes),
                               size, nullptr, FALSE, flags, nullptr,
                               nullptr, &error)) {
    Error(call, "save", "Cannot replace output file");
    return;
  }
  Bool(call, true);
}

void Handle(FlMethodChannel*, FlMethodCall* call, gpointer data) {
  auto* desktop = static_cast<Desktop*>(data);
  const gchar* method = fl_method_call_get_name(call);
  FlValue* args = fl_method_call_get_args(call);
  if (Eq(method, "stop")) {
    desktop->Stop();
    Success(call);
    return;
  }
  if (Eq(method, "mail")) {
    if (!args || fl_value_get_type(args) != FL_VALUE_TYPE_STRING) {
      Bool(call, false);
      return;
    }
    const gchar* uri = fl_value_get_string(args);
    if (!uri || !g_str_has_prefix(uri, "mailto:") ||
        strchr(uri, '\r') || strchr(uri, '\n')) {
      Bool(call, false);
      return;
    }
    g_autoptr(GObject) parent = static_cast<GObject*>(g_weak_ref_get(&desktop->window));
    g_autoptr(GError) error = nullptr;
    Bool(call, parent && gtk_show_uri_on_window(GTK_WINDOW(parent), uri,
                                               GDK_CURRENT_TIME, &error));
    return;
  }
  if (IsInput(method)) {
    FileDialog(desktop, call, method, nullptr, 0);
    return;
  }
  if (!Eq(method, "play") && !Eq(method, "jpeg") && !IsOutput(method)) {
    fl_method_call_respond_not_implemented(call, nullptr);
    return;
  }
  if (!args || fl_value_get_type(args) != FL_VALUE_TYPE_UINT8_LIST ||
      fl_value_get_length(args) == 0) {
    Error(call, "data", "Empty or invalid file");
    return;
  }
  const uint8_t* bytes = fl_value_get_uint8_list(args);
  size_t size = fl_value_get_length(args);
  if (Eq(method, "play")) Play(desktop, call, bytes, size);
  else if (Eq(method, "jpeg")) Jpeg(call, bytes, size);
  else FileDialog(desktop, call, method, bytes, size);
}

}  // namespace

void RegisterMonunDesktop(FlView* view, GtkWindow* window) {
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  FlMethodChannel* channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)), "monun/audio",
      FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(
      channel, Handle, new Desktop(window),
      [](gpointer data) { delete static_cast<Desktop*>(data); });
  g_object_set_data_full(G_OBJECT(view), "monun-desktop-channel", channel,
                        g_object_unref);
}
