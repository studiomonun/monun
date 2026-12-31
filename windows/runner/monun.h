#pragma once
#include <windows.h>
#include <objidl.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <commdlg.h>
#include <shellapi.h>
#include <mmsystem.h>
#include <algorithm>
namespace Gdiplus {using std::min; using std::max;}
#include <gdiplus.h>
#include <string>
#include <vector>
#include <algorithm>

namespace monun {
using Value=flutter::EncodableValue;
using Bytes=std::vector<uint8_t>;
using Channel=flutter::MethodChannel<Value>;
inline Bytes jpeg(const Bytes& png) {
  Bytes result;
  Gdiplus::GdiplusStartupInput init;
  ULONG_PTR token=0;
  if(Gdiplus::GdiplusStartup(&token,&init,nullptr)!=Gdiplus::Ok) return result;
  IStream *src=nullptr, *dst=nullptr;
  if(SUCCEEDED(CreateStreamOnHGlobal(nullptr,TRUE,&src)) &&
     SUCCEEDED(CreateStreamOnHGlobal(nullptr,TRUE,&dst)) &&
     SUCCEEDED(src->Write(png.data(),static_cast<ULONG>(png.size()),nullptr)) &&
     SUCCEEDED(src->Seek({},STREAM_SEEK_SET,nullptr))){
    Gdiplus::Bitmap image(src);
    const CLSID encoder={0x557cf401,0x1a04,0x11d3,{0x9a,0x73,0x00,0x00,0xf8,0x1e,0xf3,0x2e}};
    ULONG quality=96;
    Gdiplus::EncoderParameters params{};
    params.Count=1;
    params.Parameter[0]={Gdiplus::EncoderQuality,1,Gdiplus::EncoderParameterValueTypeLong,&quality};
    STATSTG st{};
    if(image.Save(dst,&encoder,&params)==Gdiplus::Ok && SUCCEEDED(dst->Stat(&st,STATFLAG_NONAME))){
      result.resize(st.cbSize.LowPart);
      ULONG count=0;
      dst->Seek({},STREAM_SEEK_SET,nullptr);
      if(FAILED(dst->Read(result.data(),st.cbSize.LowPart,&count)) || count!=result.size()) result.clear();
    }
  }
  if(src) src->Release();
  if(dst) dst->Release();
  Gdiplus::GdiplusShutdown(token);
  return result;
}
class Desktop {
  std::unique_ptr<Channel> channel;
  Bytes wave;
 public:
  ~Desktop(){PlaySoundW(nullptr,nullptr,0);}
  void attach(flutter::BinaryMessenger* messenger,HWND hwnd){
    channel=std::make_unique<Channel>(messenger,"monun/audio",&flutter::StandardMethodCodec::GetInstance());
    channel->SetMethodCallHandler([this,hwnd](const flutter::MethodCall<Value>& call,std::unique_ptr<flutter::MethodResult<Value>> reply){
      auto m=call.method_name();
      if(m=="stop"||m=="play"){PlaySoundW(nullptr,nullptr,0);wave.clear();}
      if(m=="stop"){reply->Success();return;}
      if(m=="mail"){
        auto uri=call.arguments()?std::get_if<std::string>(call.arguments()):nullptr;
        if(!uri||uri->rfind("mailto:",0)!=0){reply->Success(Value(false));return;}
        std::wstring url(uri->begin(),uri->end());
        reply->Success(Value(reinterpret_cast<INT_PTR>(ShellExecuteW(hwnd,L"open",url.c_str(),nullptr,nullptr,SW_SHOWNORMAL))>32));return;
      }
      auto bytes=call.arguments()?std::get_if<Bytes>(call.arguments()):nullptr;
      bool reading=m=="project"||m=="picture"||m=="font";
      if(!reading&&(!bytes||bytes->empty())){reply->Error("data","Empty file");return;}
      if(m=="play"){
        wave=*bytes;
        if(PlaySoundW(reinterpret_cast<LPCWSTR>(wave.data()),nullptr,SND_MEMORY|SND_ASYNC|SND_NODEFAULT)) reply->Success();
        else reply->Error("audio","Playback failed");
        return;
      }
      if(m=="jpeg"){
        auto out=jpeg(*bytes);
        if(out.empty())reply->Error("jpeg","JPEG encoding failed");else reply->Success(Value(std::move(out)));
        return;
      }
      const std::vector<std::string> permitted={"mid","wav","pdf","jpg","png","svg","hwpx","monun","zip","eml"};
      if(!reading&&std::find(permitted.begin(),permitted.end(),m)==permitted.end()){reply->NotImplemented();return;}
      std::wstring ext=reading?L"monun":std::wstring(m.begin(),m.end());
      std::wstring filter=m=="font"?L"*.ttf;*.otf":m=="picture"?L"*.png;*.jpg;*.jpeg":L"*."+ext;
      filter=filter+L'\0'+filter+L'\0';
      wchar_t path[32768]={};
      if(!reading) wcscpy_s(path,(L"MONUN."+ext).c_str());
      OPENFILENAMEW dlg{};
      dlg.lStructSize=static_cast<DWORD>(sizeof(dlg));dlg.hwndOwner=hwnd;dlg.lpstrFile=path;dlg.nMaxFile=32768;
      dlg.lpstrFilter=filter.c_str();dlg.lpstrDefExt=ext.c_str();
      dlg.Flags=OFN_NOCHANGEDIR|OFN_PATHMUSTEXIST|OFN_EXPLORER|(reading?OFN_FILEMUSTEXIST:OFN_OVERWRITEPROMPT);
      if(!(reading?GetOpenFileNameW(&dlg):GetSaveFileNameW(&dlg))){
        if(CommDlgExtendedError()) reply->Error("dialog","File dialog failed");
        else if(reading) reply->Success();else reply->Success(Value(false));
        return;
      }
      if(reading){
        HANDLE f=CreateFileW(path,GENERIC_READ,FILE_SHARE_READ,nullptr,OPEN_EXISTING,FILE_ATTRIBUTE_NORMAL,nullptr);
        if(f==INVALID_HANDLE_VALUE){reply->Error("read","Cannot open file");return;}
        LARGE_INTEGER n{};
        if(!GetFileSizeEx(f,&n)||n.QuadPart<1||n.QuadPart>(m=="project"?67108864:m=="font"?16777216:8388608)){
          CloseHandle(f);reply->Error("size","Invalid file size");return;
        }
        Bytes data(n.LowPart);DWORD count=0;
        bool ok=ReadFile(f,data.data(),n.LowPart,&count,nullptr)&&count==n.LowPart;
        CloseHandle(f);
        if(ok)reply->Success(Value(std::move(data)));else reply->Error("read","Cannot read file");
      }else{
        std::wstring temp=std::wstring(path)+L"."+std::to_wstring(GetCurrentProcessId())+L".tmp";
        HANDLE f=CreateFileW(temp.c_str(),GENERIC_WRITE,0,nullptr,CREATE_NEW,FILE_ATTRIBUTE_NORMAL,nullptr);
        if(f==INVALID_HANDLE_VALUE){reply->Error("save","Cannot create file");return;}
        DWORD count=0;
        bool ok=WriteFile(f,bytes->data(),static_cast<DWORD>(bytes->size()),&count,nullptr)&&count==bytes->size()&&FlushFileBuffers(f);
        CloseHandle(f);
        if(ok&&MoveFileExW(temp.c_str(),path,MOVEFILE_REPLACE_EXISTING|MOVEFILE_WRITE_THROUGH))reply->Success(Value(true));
        else {DeleteFileW(temp.c_str());reply->Error("save","Cannot save file");}
      }
    });
  }
};
}
