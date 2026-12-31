import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'storage_root.dart';

const languages = ['한국어', 'English', '日本語', '简体中文', 'Français'];
const translations = <String, List<String>>{
  "표시 악기명": ["Display instrument name", "表示用楽器名", "显示乐器名称", "Nom affiché de l’instrument"],
  "업데이트 확인": ["Check for updates", "更新の確認", "检查更新", "Rechercher des mises à jour"],
  "설치할 수 있는 새 버전이 없습니다.": ["No compatible update available.", "利用可能な更新はありません。", "没有可用的兼容更新。", "Aucune mise à jour compatible."],
  "업데이트를 확인하지 못했습니다.": ["Could not check for updates.", "更新を確認できませんでした。", "无法检查更新。", "Impossible de rechercher les mises à jour."],
  "새 버전이 있습니다.": ["A new version is available.", "新しいバージョンがあります。", "有新版本可用。", "Une nouvelle version est disponible."],
  "악보를 저장하고 앱을 닫은 뒤 설치하세요. 자동 설치하지 않습니다.": ["Save your scores and close MONUN before installing. Installation is not automatic.", "楽譜を保存し、MONUNを終了してからインストールしてください。自動インストールはしません。", "请先保存乐谱并关闭 MONUN，再进行安装。不会自动安装。", "Enregistrez vos partitions et fermez MONUN avant l’installation. Aucune installation automatique."],
  "SHA-256 검증 완료": ["SHA-256 verified", "SHA-256検証済み", "SHA-256 已验证", "SHA-256 vérifié"],
  "업데이트 파일을 다운로드하거나 열지 못했습니다. 체크섬을 확인하세요.": ["Could not download or open the update. Check the checksum.", "更新ファイルを取得または開けません。チェックサムを確認してください。", "无法下载或打开更新。请检查校验和。", "Impossible de télécharger ou d’ouvrir la mise à jour. Vérifiez la somme de contrôle."],
  "나중에": ["Later", "後で", "稍后", "Plus tard"],
  "다운로드": ["Download", "ダウンロード", "下载", "Télécharger"],
  "설치 파일 열기": ["Open installer", "インストーラーを開く", "打开安装程序", "Ouvrir le programme d’installation"],
  "색상": ["Hue", "色相", "色相", "Teinte"],
  "채도": ["Saturation", "彩度", "饱和度", "Saturation"],
  "내 문서": ["My scores", "マイ楽譜", "我的乐谱", "Mes partitions"],
  "새 폴더": ["New folder", "新規フォルダ", "新建文件夹", "Nouveau dossier"],
  "새 악보": ["New score", "新規楽譜", "新建乐谱", "Nouvelle partition"],
  "새 악보 설정": ["Score setup", "楽譜設定", "乐谱设置", "Configuration"],
  "모눈 원본 열기": ["Open MONUN file", "MONUNを開く", "打开 MONUN", "Ouvrir MONUN"],
  "텍스트 입력": ["Add text", "テキスト追加", "添加文本", "Ajouter du texte"],
  "텍스트 편집": ["Edit text", "テキスト編集", "编辑文本", "Modifier le texte"],
  "텍스트 이동": ["Move text", "テキスト移動", "移动文本", "Déplacer le texte"],
  "텍스트 정렬": ["Align text", "整列", "文本对齐", "Aligner le texte"],
  "텍스트 잠금": ["Lock text", "固定", "锁定文本", "Verrouiller"],
  "복제 및 순서 ▾": ["Copy & order ▾", "複製と順序 ▾", "复制与排序 ▾", "Copie et ordre ▾"],
  "독립 텍스트로 복제": [
    "Duplicate as free text",
    "独立テキストに複製",
    "复制为独立文本",
    "Dupliquer en texte libre"
  ],
  "적용 후 맨 앞으로": [
    "Apply and bring to front",
    "適用して最前面へ",
    "应用并置顶",
    "Appliquer et mettre devant"
  ],
  "적용 후 맨 뒤로": [
    "Apply and send to back",
    "適用して最背面へ",
    "应用并置底",
    "Appliquer et mettre derrière"
  ],
  "지면 중앙으로": ["Center on page", "ページ中央へ", "页面居中", "Centrer sur la page"],
  "취소": ["Cancel", "キャンセル", "取消", "Annuler"],
  "삭제": ["Delete", "削除", "删除", "Supprimer"],
  "적용": ["Apply", "適用", "应用", "Appliquer"],
  "확인": ["OK", "確認", "确定", "OK"],
  "닫기": ["Close", "閉じる", "关闭", "Fermer"],
  "라이선스": ["Licenses", "ライセンス", "许可证", "Licences"],
  "추가": ["Add", "追加", "添加", "Ajouter"],
  "악보 구성": ["Layout", "レイアウト", "布局", "Mise en page"],
  "저장": ["Save", "保存", "保存", "Enregistrer"],
  "편집 시작": ["Start editing", "編集開始", "开始编辑", "Modifier"],
  "내보내기": ["Export", "書き出し", "导出", "Exporter"],
  "인쇄 미리보기": ["Print preview", "印刷プレビュー", "打印预览", "Aperçu"],
  "실행 취소": ["Undo", "元に戻す", "撤销", "Annuler"],
  "다시 실행": ["Redo", "やり直す", "重做", "Rétablir"],
  "이름 변경": ["Rename", "名前変更", "重命名", "Renommer"],
  "저장 후 나가기": ["Save and exit", "保存して終了", "保存并退出", "Enregistrer et quitter"],
  "저장 안 함": ["Discard", "保存しない", "不保存", "Ignorer"],
  "저장하고 나갈까요?": [
    "Save before closing?",
    "保存しますか？",
    "保存后退出？",
    "Enregistrer avant de quitter ?"
  ],
  "글자 크기": ["Size", "サイズ", "字号", "Taille"],
  "굵게": ["Bold", "太字", "粗体", "Gras"],
  "기울임": ["Italic", "斜体", "斜体", "Italique"],
  "밑줄": ["Underline", "下線", "下划线", "Souligné"],
  "취소선": ["Strike", "取り消し線", "删除线", "Barré"],
  "세로쓰기": ["Vertical", "縦書き", "竖排", "Vertical"],
  "테두리": ["Border", "枠線", "边框", "Bordure"],
  "글꼴": ["Font", "フォント", "字体", "Police"],
  "내용": ["Text", "本文", "内容", "Texte"],
  "위치와 영역 크기": ["Position and size", "位置とサイズ", "位置和大小", "Position et taille"],
  "페이지 추가": ["Add page", "ページ追加", "添加页面", "Ajouter une page"],
  "현재 페이지 삭제": ["Delete page", "ページ削除", "删除本页", "Supprimer la page"],
  "모눈 설정": ["Settings", "設定", "设置", "Réglages"],
  "백": ["Baek", "白", "白", "Blanc"],
  "화이트": ["Light", "ライト", "浅色", "Clair"],
  "묵": ["Muk", "墨", "墨", "Encre"],
  "다크": ["Dark", "ダーク", "深色", "Sombre"],
  "소목": ["Somok", "蘇木", "苏木", "Somok"],
  "미색과 브라운": ["Ivory and brown", "アイボリーと茶色", "象牙白与棕色", "Ivoire et brun"],
  "따뜻한 미색 지면과 차분한 갈색의 전통미": [
    "Warm ivory and muted brown, inspired by tradition",
    "温かな生成りと落ち着いた茶色が織りなす伝統美",
    "温润的米白与沉静的棕色，呈现传统之美",
    "Ivoire chaleureux et brun doux, au charme traditionnel"
  ],
  "시스템 설정": ["System", "システム設定", "跟随系统", "Système"],
  "기기의 라이트·다크 모드에 맞춥니다.": [
    "Match the system light or dark theme.",
    "端末の表示モードに合わせます。",
    "跟随系统的浅色或深色模式。",
    "Suivre le thème clair ou sombre du système."
  ],
  "화면 테마": ["Theme", "テーマ", "主题", "Thème"],
  "모눈": ["MONUN", "MONUN", "MONUN", "MONUN"],
  "왼쪽": ["Left", "左", "左", "Gauche"],
  "오른쪽": ["Right", "右", "右", "Droite"],
  "위": ["Top", "上", "上", "Haut"],
  "아래": ["Bottom", "下", "下", "Bas"],
  "왼쪽 위": ["Top left", "左上", "左上", "En haut à gauche"],
  "오른쪽 위": ["Top right", "右上", "右上", "En haut à droite"],
  "왼쪽 아래": ["Bottom left", "左下", "左下", "En bas à gauche"],
  "오른쪽 아래": ["Bottom right", "右下", "右下", "En bas à droite"],
  "악곡명란": ["Movement title", "楽曲名欄", "曲名栏", "Titre du mouvement"],
  "위쪽": ["Top", "上", "上", "Haut"],
  "너비": ["Width", "幅", "宽度", "Largeur"],
  "높이": ["Height", "高さ", "高度", "Hauteur"],
  "위치와 크기": ["Position and size", "位置とサイズ", "位置和大小", "Position et taille"],
  "인쇄 영역 왼쪽 위가 기준입니다.": [
    "Measured from the top left of the print area.",
    "印刷領域の左上が基準です。",
    "以打印区域左上角为原点。",
    "Origine en haut à gauche de la zone imprimable."
  ],
  "위치와 크기를 확인해 주세요.": [
    "Check the position and size.",
    "位置とサイズを確認してください。",
    "请检查位置和大小。",
    "Vérifiez la position et la taille."
  ],
  "이동 취소": ["Cancel move", "移動を取消", "取消移动", "Annuler"],
  "위치 찍기": ["Place by click", "位置を指定", "点击定位", "Placer"],
  "글자에 맞추기": ["Fit to text", "文字に合わせる", "适应文字", "Ajuster au texte"],
  "맨 앞으로": ["Bring to front", "最前面へ", "置顶", "Premier plan"],
  "맨 뒤로": ["Send to back", "最背面へ", "置底", "Arrière-plan"],
  "지면에서 옮길 위치를 누르세요.": [
    "Click the new position on the page.",
    "移動先をクリックしてください。",
    "点击页面上的目标位置。",
    "Cliquez sur la destination."
  ],
  "방향키 0.25 mm  ·  Shift 함께 2 mm": [
    "Arrow keys move by 0.25 mm or 2 mm with Shift.",
    "矢印キー 0.25 mm · Shift併用 2 mm",
    "方向键 0.25 mm · 按住Shift 2 mm",
    "Flèches 0,25 mm · Avec Maj 2 mm"
  ],
  "창 추가": ["Add box", "枠を追加", "添加文本框", "Ajouter un cadre"],
  "대곡명란": ["Work title", "作品名欄", "作品名栏", "Titre de l’œuvre"],
  "모음곡이나 전체 작품의 이름": [
    "Name of the suite or complete work",
    "組曲または作品全体の名前",
    "组曲或整部作品的名称",
    "Nom de la suite ou de l’œuvre"
  ],
  "개별 악곡의 이름": [
    "Title of this movement",
    "個別の楽曲名",
    "单曲名称",
    "Titre du mouvement"
  ],
  "장 표시란": ["Section", "楽章欄", "乐章栏", "Section"],
  "장의 시작이나 순서": [
    "Section start or number",
    "楽章の開始または順序",
    "乐章起点或序号",
    "Début ou numéro de section"
  ],
  "악기명란": ["Instrument name", "楽器名欄", "乐器名栏", "Instrument"],
  "악기 또는 성부": [
    "Instrument or part",
    "楽器またはパート",
    "乐器或声部",
    "Instrument ou partie"
  ],
  "작곡자란": ["Composer", "作曲者欄", "作曲者栏", "Compositeur"],
  "작곡·편곡 또는 채보자": [
    "Composer, arranger or transcriber",
    "作曲者・編曲者・採譜者",
    "作曲、编曲或记谱者",
    "Composition, arrangement ou transcription"
  ],
  "자유 창": ["Free text box", "自由枠", "自由文本框", "Cadre libre"],
  "가사, 설명, 주석": [
    "Lyrics, notes or comments",
    "歌詞、説明、注釈",
    "歌词、说明、注释",
    "Paroles et notes"
  ],
  "창": ["Boxes", "枠", "文本框", "Cadres"],
  "대강별 정간 수": ["Cells per group", "グループごとのマス数", "每组格数", "Cases par groupe"],
  "대강 경계 · 위아래로 이동": [
    "Drag the group boundary up or down.",
    "境界線を上下にドラッグ",
    "上下拖动分组边界",
    "Déplacer la limite verticalement"
  ],
  "위쪽 여백 높이": ["Top margin height", "上余白の高さ", "上边距高度", "Marge du haut"],
  "아래쪽 여백 높이": ["Bottom margin height", "下余白の高さ", "下边距高度", "Marge du bas"],
  "첫 행 앞 여백": [
    "Space before first column",
    "最初の列の前の余白",
    "首列前边距",
    "Marge avant la première colonne"
  ],
  "장단 행 삭제": [
    "Delete rhythm row",
    "リズム行を削除",
    "删除节奏行",
    "Supprimer la ligne rythmique"
  ],
  "첫 각에 입력한 장단 기호도 삭제됩니다.": [
    "This also removes rhythm marks in the first column.",
    "最初の列のリズム記号も削除します。",
    "首列的节奏符号也将删除。",
    "Les signes rythmiques de la première colonne seront aussi supprimés."
  ],
  "기호가 있는 행간은 너비를 0으로 줄일 수 없습니다.": [
    "A gap containing symbols cannot be reduced to zero.",
    "記号のある列間の幅は0にできません。",
    "有符号时列间距不能为零。",
    "Un espace contenant des signes ne peut pas être réduit à zéro."
  ],
  "줄 수 줄이기": ["Reduce lines", "行を減らす", "减少行数", "Réduire les lignes"],
  "정간 수 줄이기": ["Reduce cells", "マスを減らす", "减少格数", "Réduire les cases"],
  "줄이기": ["Reduce", "減らす", "减少", "Réduire"],
  "행간과 여백": ["Spacing and margins", "間隔と余白", "间距和边距", "Espacement et marges"],
  "크기와 표시": ["Size and display", "サイズと表示", "大小和显示", "Taille et affichage"],
  "정렬과 보조선": [
    "Alignment and guides",
    "整列とガイド",
    "对齐和参考线",
    "Alignement et repères"
  ],
  "줄 배치": ["Line layout", "行の配置", "行布局", "Disposition des lignes"],
  "대강": ["Beat groups", "拍のグループ", "节拍分组", "Groupes de temps"],
  "장단": ["Rhythm", "リズム", "节奏", "Rythme"],
  "텍스트": ["Text", "テキスト", "文本", "Texte"],
  "구성 도구": ["Layout tools", "配置ツール", "布局工具", "Outils de mise en page"],
  "모두 접기": ["Collapse all", "すべて折りたたむ", "全部折叠", "Tout replier"],
  "모두 펼치기": ["Expand all", "すべて展開", "全部展开", "Tout déplier"],
  "배치": ["Layout", "配置", "布局", "Disposition"],
  "행간": ["Column gap", "列間", "列间距", "Entrecolonnes"],
  "정렬": ["Align", "整列", "对齐", "Aligner"],
  "정간": ["Cell", "マス", "格", "Case"],
  "각/줄": ["Columns per line", "列／行", "列/行", "Col./ligne"],
  "자동": ["Auto", "自動", "自动", "Auto"],
  "줄 사이 여백": ["Line spacing", "行間", "行间距", "Interligne"],
  "대강 줄이기": ["Fewer groups", "グループを減らす", "减少分组", "Moins de groupes"],
  "나누지 않음": ["No groups", "分割なし", "不分组", "Sans groupes"],
  "대강 늘리기": ["More groups", "グループを増やす", "增加分组", "Plus de groupes"],
  "숫자를 눌러 입력하거나 갈색 손잡이를 끌어 조절하세요.": [
    "Click a number to edit or drag the brown handle.",
    "数字をクリックするか茶色のハンドルをドラッグします。",
    "点击数字或拖动棕色控制点。",
    "Cliquez sur un nombre ou faites glisser la poignée brune."
  ],
  "창 편집": ["Edit box", "枠を編集", "编辑文本框", "Modifier le cadre"],
  "창 삭제": ["Delete box", "枠を削除", "删除文本框", "Supprimer le cadre"],
  "악곡명란 · 구분선 고정": [
    "Lock title and divider",
    "曲名欄と区切り線を固定",
    "锁定曲名栏和分隔线",
    "Verrouiller le titre et le séparateur"
  ],
  "고정 해제 후 자유 배치": [
    "Unlock for free placement",
    "固定を解除して移動",
    "解锁后自由放置",
    "Déverrouiller pour déplacer"
  ],
  "세로선을 좌우로 끌어 너비를 조절하세요.": [
    "Drag the vertical line to adjust width.",
    "縦線を左右にドラッグして幅を調整します。",
    "左右拖动竖线调整宽度。",
    "Déplacez la ligne verticale pour ajuster la largeur."
  ],
  "장단 추가": ["Add rhythm", "リズムを追加", "添加节奏", "Ajouter un rythme"],
  "장단 기호 입력": ["Enter rhythm marks", "リズム記号を入力", "输入节奏符号", "Saisir le rythme"],
  "장단 기호는 이 페이지의 첫 각에만 표시됩니다.": [
    "Rhythm marks appear only in the first column of this page.",
    "リズム記号はこのページの最初の列のみ表示します。",
    "节奏符号仅显示在此页首列。",
    "Les signes rythmiques figurent seulement dans la première colonne de cette page."
  ],
  "누르거나 드래그하세요 · 취소": [
    "Click or drag · Cancel",
    "クリックかドラッグ・取消",
    "点击或拖动 · 取消",
    "Cliquer ou glisser · Annuler"
  ],
  "위치와 크기를 지정해 텍스트 입력": [
    "Choose position and size for text",
    "位置とサイズを指定して入力",
    "指定位置和大小后输入文本",
    "Définir la position et la taille du texte"
  ],
  "정간 영역": ["Grid area", "井間領域", "井间区域", "Grille"],
  "내용과 서식 편집": [
    "Edit content and style",
    "内容と書式を編集",
    "编辑内容和格式",
    "Modifier le texte et le style"
  ],
  "좌우 대칭 복제": ["Mirror copy", "左右反転して複製", "水平镜像复制", "Copie miroir"],
  "구분선 위치": ["Divider position", "区切り線の位置", "分隔线位置", "Position du séparateur"],
  "기존 구분선 숨기기": [
    "Hide existing divider",
    "既存の区切り線を隠す",
    "隐藏现有分隔线",
    "Masquer le séparateur existant"
  ],
  "위쪽 여백": ["Top margin", "上余白", "上边距", "Marge haute"],
  "아래쪽 여백": ["Bottom margin", "下余白", "下边距", "Marge basse"],
  "행간 너비": ["Gap width", "列間隔", "列间距", "Espacement"],
  "각별 행간 너비": ["Gap by column", "列ごとの間隔", "单列间距", "Espacement par colonne"],
  "전체 동일하게": ["Apply to all", "すべてに適用", "全部应用", "Appliquer à tout"],
  "대곡명란 너비": [
    "Work title width",
    "作品名欄の幅",
    "作品名栏宽度",
    "Largeur du titre principal"
  ],
  "악곡명란 너비": ["Movement title width", "曲名欄の幅", "曲名栏宽度", "Largeur du titre"],
  "상단에 문서명 표시": [
    "Show document title at top",
    "上部に文書名を表示",
    "顶部显示文档名",
    "Afficher le titre en haut"
  ],
  "페이지 번호 표시": [
    "Show page numbers",
    "ページ番号を表示",
    "显示页码",
    "Afficher les numéros de page"
  ],
  "보조선": ["Guides", "ガイド", "参考线", "Repères"],
  "자동 맞춤": ["Snap", "自動吸着", "自动吸附", "Magnétisme"],
  "가로 중앙": ["Center horizontally", "水平中央", "水平居中", "Centrer horizontalement"],
  "세로 중앙": ["Center vertically", "垂直中央", "垂直居中", "Centrer verticalement"],
  "좌우 대칭": ["Mirror horizontally", "左右反転", "水平翻转", "Miroir horizontal"],
  "상하 대칭": ["Mirror vertically", "上下反転", "垂直翻转", "Miroir vertical"],
  "이동": ["Move", "移動", "移动", "Déplacer"],
  "비율 유지 중": ["Proportions locked", "縦横比固定中", "已锁定比例", "Proportions fixes"],
  "Shift + 모서리 · 비율 유지": [
    "Shift + corner to keep proportions",
    "Shift＋角・縦横比維持",
    "Shift + 角点 · 保持比例",
    "Maj + coin · Proportions fixes"
  ],
  "설계 실행 취소": ["Undo layout", "配置を元に戻す", "撤销布局", "Annuler la disposition"],
  "설계 다시 실행": ["Redo layout", "配置をやり直す", "重做布局", "Rétablir la disposition"],
  "문서 저장": ["Save document", "文書を保存", "保存文档", "Enregistrer"],
  "이름": ["Name", "名前", "名称", "Nom"],
  "삭제 확인": ["Confirm deletion", "削除の確認", "确认删除", "Confirmer la suppression"],
  "원본 열기": ["Open original", "原本を開く", "打开原文件", "Ouvrir le fichier"],
  "원본을 열지 못했습니다. 64MB 이하의 .monun 파일인지 확인하세요.": [
    "Cannot open the file. Choose a .monun file up to 64 MB.",
    "64 MB以下の.monunファイルを選んでください。",
    "无法打开，请选择不超过64 MB的.monun文件。",
    "Ouverture impossible. Choisissez un fichier .monun de 64 Mo maximum."
  ],
  "폴더 이름 변경": ["Rename folder", "フォルダー名を変更", "重命名文件夹", "Renommer le dossier"],
  "내용이 있는 폴더는 삭제할 수 없습니다. 먼저 문서를 이동해 주세요.": [
    "Move all scores out before deleting this folder.",
    "削除する前に中の楽譜を移動してください。",
    "请先移出所有乐谱，再删除文件夹。",
    "Déplacez les partitions avant de supprimer le dossier."
  ],
  "악보 이름 변경": ["Rename score", "楽譜名を変更", "重命名乐谱", "Renommer la partition"],
  "이동할 폴더": ["Destination folder", "移動先", "目标文件夹", "Dossier cible"],
  "다시 열기": ["Reopen", "再度開く", "重新打开", "Rouvrir"],
  "복제": ["Duplicate", "複製", "复制", "Dupliquer"],
  "폴더 이동": ["Move to folder", "フォルダーに移動", "移至文件夹", "Déplacer"],
  "상위 폴더": ["Parent folder", "親フォルダー", "上级文件夹", "Dossier parent"],
  "현재 폴더 검색": ["Search this folder", "フォルダー内検索", "搜索当前文件夹", "Rechercher ici"],
  "격자로 보기": ["Grid view", "グリッド表示", "网格视图", "Grille"],
  "목록으로 보기": ["List view", "リスト表示", "列表视图", "Liste"],
  "다시 저장": ["Retry save", "保存を再試行", "重新保存", "Réessayer"],
  "첫 악보를 만들어 보세요": [
    "Create your first score",
    "最初の楽譜を作成",
    "创建第一份乐谱",
    "Créez votre première partition"
  ],
  "검색 결과가 없습니다": ["No results", "該当なし", "无搜索结果", "Aucun résultat"],
  "용지와 정간을 정한 뒤 지면을 자유롭게 배치할 수 있습니다.": [
    "Choose paper and cells, then arrange the page freely.",
    "用紙とマスを選んで自由に配置できます。",
    "选择纸张和网格，然后自由排版。",
    "Choisissez le papier et la grille, puis composez votre page."
  ],
  "폴더나 악보 이름을 다시 확인해 주세요.": [
    "Check the folder or score name.",
    "フォルダー名か楽譜名を確認してください。",
    "请检查文件夹或乐谱名称。",
    "Vérifiez le nom du dossier ou de la partition."
  ],
  "새 정간보": ["New Jeongganbo", "新しい井間譜", "新井间谱", "Nouveau jeongganbo"],
  "한 각의 정간 수": ["Cells per column", "1列のマス数", "每列格数", "Cases par colonne"],
  "악보 제목": ["Score title", "楽譜のタイトル", "乐谱标题", "Titre de la partition"],
  "제목을 입력하세요.": [
    "Enter a title.",
    "タイトルを入力してください。",
    "请输入标题。",
    "Saisissez un titre."
  ],
  "악보 형식 · 독주보 / 총보": [
    "Score type · Solo or ensemble",
    "楽譜形式 · 独奏／総譜",
    "乐谱类型 · 独奏/总谱",
    "Partition · Solo ou ensemble"
  ],
  "용지": ["Paper", "用紙", "纸张", "Papier"],
  "용지 크기": ["Paper size", "用紙サイズ", "纸张大小", "Format du papier"],
  "세로": ["Portrait", "縦", "纵向", "Portrait"],
  "가로": ["Landscape", "横", "横向", "Paysage"],
  "여백": ["Margins", "余白", "边距", "Marges"],
  "정간 구조": ["Grid structure", "グリッド構造", "网格结构", "Structure de la grille"],
  "한 줄의 각 수": ["Columns per line", "1行の列数", "每行列数", "Colonnes par ligne"],
  "기본 소박": [
    "Default subdivisions",
    "初期分割数",
    "默认细分数",
    "Subdivisions par défaut"
  ],
  "시작 페이지 수": ["Initial page count", "初期ページ数", "初始页数", "Pages initiales"],
  "장단 기호 확인": [
    "Check rhythm marks",
    "リズム記号の確認",
    "检查节奏符号",
    "Vérifier le rythme"
  ],
  "변경": ["Change", "変更", "更改", "Modifier"],
  "음정": ["Pitch", "音高", "音高", "Hauteur"],
  "정간 설정": ["Cell settings", "マス設定", "格设置", "Cases"],
  "시김새": ["Ornaments", "装飾音", "装饰音", "Ornements"],
  "악상기호": ["Expression", "発想記号", "表情记号", "Expression"],
  "정간 배열": ["Grid layout", "グリッド配置", "网格布局", "Grille"],
  "음역을 벗어나는 음이 있어 선택 범위를 그대로 두었습니다.": [
    "Some notes would be out of range. The selection was left unchanged.",
    "音域外の音があるため変更しませんでした。",
    "部分音符超出音域，未更改选区。",
    "Sélection inchangée car certaines notes sortent de la tessiture."
  ],
  "율명이 있는 음을 선택하거나 여러 음 입력을 먼저 확정해 주세요.": [
    "Select a pitched note or confirm multiple notes first.",
    "音を選ぶか複数音の入力を確定してください。",
    "请选择音符或先确认多音输入。",
    "Sélectionnez une note ou validez la saisie multiple."
  ],
  "저장하지 않으면 마지막 직접 저장 이후의 변경을 취소합니다.": [
    "Unsaved changes since the last manual save will be lost.",
    "最後の手動保存後の変更が失われます。",
    "将丢失上次手动保存后的更改。",
    "Les modifications depuis le dernier enregistrement manuel seront perdues."
  ],
  "계속 편집": ["Keep editing", "編集を続ける", "继续编辑", "Continuer"],
  "저장하지 못했습니다. 편집을 계속할 수 있습니다.": [
    "Save failed. You can continue editing.",
    "保存できません。編集は続けられます。",
    "保存失败，可继续编辑。",
    "Échec de l’enregistrement. Vous pouvez continuer."
  ],
  "파트 삭제": ["Remove part", "パート削除", "删除声部", "Retirer une partie"],
  "총보": ["Full score", "総譜", "总谱", "Partition complète"],
  "기기에 저장됨": [
    "Saved on device",
    "端末に保存済み",
    "已保存到本机",
    "Enregistré sur cet appareil"
  ],
  "정간을 선택한 후 소박이나 율명을 입력하세요.": [
    "Select a cell to enter pitches or subdivisions.",
    "マスを選んで音や分割を入力します。",
    "选择格子后输入音高或细分节拍。",
    "Sélectionnez une case pour saisir les notes ou subdivisions."
  ],
  "전체": ["All", "すべて", "全部", "Tout"],
  "장구 고법": ["Janggu strokes", "チャング奏法", "长鼓打法", "Frappes de janggu"],
  "기호 라이브러리를 불러오지 못했습니다.": [
    "Cannot load the symbol library.",
    "記号を読み込めません。",
    "无法加载符号库。",
    "Chargement des symboles impossible."
  ],
  "저장 중…": ["Saving…", "保存中…", "正在保存…", "Enregistrement…"],
  "자동 저장됨": ["Autosaved", "自動保存済み", "已自动保存", "Enregistré automatiquement"],
  "저장 실패 · 저장 버튼으로 재시도": [
    "Save failed. Use Save to retry.",
    "保存失敗 · 保存ボタンで再試行",
    "保存失败 · 点击保存重试",
    "Échec · Cliquez sur Enregistrer"
  ],
  "페이지 삭제": ["Delete page", "ページを削除", "删除页面", "Supprimer la page"],
  "전체 문서 용지 설정": [
    "Page setup for entire score",
    "文書全体の用紙設定",
    "整个文档的纸张设置",
    "Format de tout le document"
  ],
  "모든 페이지에 적용됩니다. 악보 내용은 유지됩니다.": [
    "Applies to all pages. Score content is preserved.",
    "全ページに適用します。楽譜の内容は維持されます。",
    "应用到所有页面。乐谱内容保持不变。",
    "Toutes les pages seront modifiées sans changer la musique."
  ],
  "다시 실행했습니다.": ["Redone", "やり直しました", "已重做", "Action rétablie"],
  "실행을 취소했습니다.": ["Undone", "元に戻しました", "已撤销", "Action annulée"],
  "각을 줄일 수 없습니다": [
    "Cannot remove column",
    "列を削除できません",
    "无法删除列",
    "Impossible de retirer la colonne"
  ],
  "뒤쪽 정간의 음이나 행간 기호를 먼저 옮기세요.": [
    "Move notes and gap marks from the last cells first.",
    "末尾の音や列間記号を先に移動してください。",
    "请先移动末尾的音符或列间符号。",
    "Déplacez les notes ou signes des dernières cases."
  ],
  "기존 분할을 유지합니다. 각 소박에 1~3음씩 입력해 주세요.": [
    "Existing divisions are kept. Enter one to three notes per subdivision.",
    "現在の分割を維持します。各区分に1～3音を入力してください。",
    "保留现有细分。每个分拍输入1至3个音。",
    "Divisions conservées. Saisissez 1 à 3 notes par subdivision."
  ],
  "네 음의 소박 배치": ["Group four notes", "4音の配置", "四音分组", "Grouper quatre notes"],
  "2소박": ["2 subdivisions", "2分割", "二等分", "2 subdivisions"],
  "3소박": ["3 subdivisions", "3分割", "三等分", "3 subdivisions"],
  "소박별로 묶을 음을 선택하세요.": [
    "Choose how to group the notes.",
    "音のグループを選択します。",
    "请选择音符分组。",
    "Choisissez le regroupement des notes."
  ],
  "정간 전체 입력": ["Fill entire cell", "マス全体に入力", "填充整格", "Remplir la case"],
  "이 정간의 기존 율명을 네 음으로 바꿉니다. 각 소박의 시김새는 해당 소박의 첫 음에 유지됩니다. 계속하시겠습니까?": [
    "Replace the pitches with four notes? Ornaments stay on the first note of each subdivision.",
    "4音で置き換えますか？装飾は各区分の最初の音に残ります。",
    "替换为四个音吗？装饰音保留在各分拍首音上。",
    "Remplacer par quatre notes ? Chaque ornement reste sur la première note de sa subdivision."
  ],
  "행간 너비나 첫 행 앞 여백을 늘려 주세요.": [
    "Increase the gap or the margin before the first column.",
    "列間隔か最初の列の余白を広げてください。",
    "请增大列间距或首列前边距。",
    "Augmentez l’espacement ou la marge initiale."
  ],
  "악보 구성 · 행간과 여백": [
    "Layout · Spacing and margins",
    "配置 · 間隔と余白",
    "布局 · 间距和边距",
    "Disposition · Espacement et marges"
  ],
  "이미 기호가 있는 자리입니다. 빈 곳을 선택해 주세요.": [
    "A mark already exists here. Choose an empty position.",
    "記号があります。空の場所を選択してください。",
    "已有符号，请选择空位。",
    "Un signe existe déjà. Choisissez un emplacement libre."
  ],
  "기호를 불러오는 중입니다. 잠시 후 다시 눌러 주세요.": [
    "Loading symbols. Try again shortly.",
    "記号を読み込み中です。再試行してください。",
    "正在加载符号，请稍后重试。",
    "Chargement des symboles. Réessayez dans un instant."
  ],
  "행간 기호를 삭제했습니다.": [
    "Gap mark deleted.",
    "列間記号を削除しました。",
    "已删除列间符号。",
    "Signe entre colonnes supprimé."
  ],
  "취소  Esc": ["Cancel  Esc", "取消 Esc", "取消 Esc", "Annuler Esc"],
  "율명 옆": ["Beside pitch", "音名の横", "音名旁", "Près de la note"],
  "기호를 고른 뒤 행간을 누르세요. 행간을 우클릭해도 기호를 고를 수 있어요.": [
    "Choose a symbol and click a gap. You can also right-click a gap to select a symbol.",
    "記号を選び列間をクリックします。右クリックでも選択できます。",
    "选择符号后点击列间，也可右键选择。",
    "Choisissez un signe et cliquez entre les colonnes. Le clic droit permet aussi de le choisir."
  ],
  "요성 물결선 그리기": [
    "Draw vibrato wave",
    "ビブラート波線を描く",
    "绘制颤音波线",
    "Tracer le vibrato"
  ],
  "앞시김새": ["Leading ornament", "前飾音", "前装饰音", "Ornement initial"],
  "시김새 직접 입력": [
    "Custom ornament",
    "装飾音を直接入力",
    "手动输入装饰音",
    "Ornement personnalisé"
  ],
  "악상기호 직접 입력": [
    "Custom expression",
    "発想記号を直接入力",
    "手动输入表情记号",
    "Expression personnalisée"
  ],
  "문자·기호": ["Text or symbol", "文字・記号", "文字和符号", "Texte ou signe"],
  "예: ∧, ~ 또는 전용 기호": [
    "Example: ∧, ~ or a special symbol",
    "例：∧、~、専用記号",
    "例如 ∧、~ 或专用符号",
    "Exemple : ∧, ~ ou signe spécial"
  ],
  "사용자 기호": ["Custom symbol", "カスタム記号", "自定义符号", "Signe personnalisé"],
  "기타": ["Other", "その他", "其他", "Autres"],
  "직접 입력": ["Manual input", "直接入力", "手动输入", "Saisie manuelle"],
  "선택한 소박의 율명과 시김새를 지웠습니다.": [
    "Cleared pitch and ornaments in the selected subdivision.",
    "選択した区分の音と装飾を消去しました。",
    "已清除所选分拍的音符和装饰音。",
    "Notes et ornements de la subdivision effacés."
  ],
  "계속": ["Continue", "続行", "继续", "Continuer"],
  "소박 축소": [
    "Reduce subdivisions",
    "分割を減らす",
    "减少分拍",
    "Réduire les subdivisions"
  ],
  "분할을 합쳤습니다.": [
    "Divisions merged.",
    "分割を結合しました。",
    "已合并分拍。",
    "Subdivisions réunies."
  ],
  "한 정간의 소박 설정": [
    "Subdivisions per cell",
    "1マスの分割数",
    "每格分拍数",
    "Subdivisions par case"
  ],
  "한 정간(1박)을 몇 개의 같은 길이 소박으로 나눌지 선택하세요.": [
    "Choose the number of equal subdivisions for one beat.",
    "1拍を何等分するか選択します。",
    "选择每拍的等分数。",
    "Choisissez le nombre de subdivisions par temps."
  ],
  "연속 입력": ["Continuous input", "連続入力", "连续输入", "Saisie continue"],
  "악보 이동": ["Navigate score", "楽譜内移動", "乐谱导航", "Navigation"],
  "첫 소박입니다.": [
    "First subdivision",
    "最初の区分です。",
    "已到首个分拍。",
    "Première subdivision."
  ],
  "마지막 소박입니다.": [
    "Last subdivision",
    "最後の区分です。",
    "已到最后一个分拍。",
    "Dernière subdivision."
  ],
  "기호가 있는 각의 여백을 먼저 넓혀 주세요.": [
    "Widen the margin for the column with marks first.",
    "記号のある列の余白を広げてください。",
    "请增大有符号的列的边距。",
    "Élargissez la marge de la colonne contenant des signes."
  ],
  "정간 삭제": ["Delete cell", "マス削除", "删除格", "Supprimer une case"],
  "악보 크기를 변경했습니다.": [
    "Score resized.",
    "楽譜サイズを変更しました。",
    "已调整乐谱大小。",
    "Partition redimensionnée."
  ],
  "율명·시김새·분박 구조를 포함한 JSON을 복사했습니다.": [
    "Copied JSON with pitches, ornaments and subdivisions.",
    "音、装飾、分割をJSONにコピーしました。",
    "已复制音高、装饰音和分拍结构的JSON。",
    "Notes, ornements et subdivisions copiés en JSON."
  ],
  "악보 JSON이 복사되었습니다.": [
    "Score JSON copied.",
    "楽譜JSONをコピーしました。",
    "已复制乐谱JSON。",
    "Partition copiée en JSON."
  ],
  "악보 페이지 데이터 불러오기 (JSON)": [
    "Import page data (JSON)",
    "ページデータ読込 (JSON)",
    "导入页面数据 (JSON)",
    "Importer la page (JSON)"
  ],
  "v1~v3 악보 JSON을 붙여넣으세요.": [
    "Paste score JSON from versions 1 to 3.",
    "v1～v3の楽譜JSONを貼り付けてください。",
    "粘贴v1至v3乐谱JSON。",
    "Collez le JSON de partition v1 à v3."
  ],
  "불러오기": ["Import", "読み込む", "导入", "Importer"],
  "악보를 불러왔습니다.": [
    "Score imported.",
    "楽譜を読み込みました。",
    "已导入乐谱。",
    "Partition importée."
  ],
  "올바른 모눈 JSON이 아닙니다.": [
    "Invalid MONUN JSON.",
    "無効なMONUN JSONです。",
    "无效的MONUN JSON。",
    "JSON MONUN invalide."
  ],
  "편집 도구": ["Editing tools", "編集ツール", "编辑工具", "Outils"],
  "배열 적용": ["Apply layout", "配置を適用", "应用布局", "Appliquer"],
  "정간 추가": ["Add cell", "マス追加", "添加格", "Ajouter une case"],
  "각 추가": ["Add column", "列追加", "添加列", "Ajouter une colonne"],
  "각 삭제": ["Delete column", "列削除", "删除列", "Supprimer une colonne"],
  "2등분": ["Split in two", "2等分", "二等分", "Diviser en 2"],
  "3등분": ["Split in three", "3等分", "三等分", "Diviser en 3"],
  "한 단계 위로": ["Up one level", "1階層上へ", "上一级", "Niveau supérieur"],
  "분박 모양": ["Rhythm pattern", "分割パターン", "分拍模式", "Motif"],
  "각별 장단": ["Column rhythm", "列別リズム", "各列节奏", "Rythme par colonne"],
  "합치기": ["Merge", "結合", "合并", "Fusionner"],
  "다음 소박": ["Next subdivision", "次の区分", "下个分拍", "Subdivision suivante"],
  "율명을 입력하려면 하위 소박을 선택하세요.": [
    "Select a subdivision to enter a pitch.",
    "音名を入力する区分を選択してください。",
    "请选择分拍后输入音名。",
    "Choisissez une subdivision pour saisir la note."
  ],
  "여러 음 모아 입력": ["Enter multiple notes", "複数音を入力", "输入多个音符", "Saisie multiple"],
  "입력 후 다음 칸으로 이동": [
    "Advance after input",
    "入力後に次へ",
    "输入后前进",
    "Avancer après saisie"
  ],
  "모아 입력": ["Multi-note input", "複数入力", "多音输入", "Saisie multiple"],
  "율명 적용": ["Apply pitch", "音名を適用", "应用音名", "Valider"],
  "율명만 지우기": ["Clear pitch only", "音名のみ消去", "仅清除音名", "Effacer la note"],
  "소박 전체 지우기": ["Clear subdivision", "区分を消去", "清除分拍", "Effacer la subdivision"],
  "음고 표현": ["Pitch effects", "音高表現", "音高表现", "Effets de hauteur"],
  "표현·관악 주법": [
    "Expression and wind techniques",
    "表現・管楽奏法",
    "表现与吹奏",
    "Instruments à vent"
  ],
  "기타 장단": ["Other rhythms", "その他のリズム", "其他节奏", "Autres rythmes"],
  "자동으로 빈칸에는 장구 기호를 넣고, 음이 있으면 오른쪽에 붙입니다.": [
    "Insert a drum mark in an empty cell or attach it to the right of an existing note.",
    "空のマスには打楽器記号を入れ、音があれば右に置きます。",
    "空格内插入鼓点，有音符时放在右侧。",
    "La frappe se place dans la case vide ou à droite de la note."
  ],
  "선택한 음 옆에 기호를 추가합니다.": [
    "Place a mark next to the selected note.",
    "選択音の横に記号を置きます。",
    "符号放在所选音符旁。",
    "Le signe se place près de la note."
  ],
  "삽입 위치": ["Insert at", "挿入位置", "插入位置", "Position"],
  "기호 분류": ["Symbol category", "記号分類", "符号分类", "Catégorie"],
  "니레, 니나, 요성…": [
    "Nire, Nina, vibrato…",
    "ニレ、ニナ、ビブラート…",
    "Nire、Nina、颤音…",
    "Nire, Nina, vibrato…"
  ],
  "셈여림, 시가, 주법…": [
    "Dynamics, duration, technique…",
    "強弱、音価、奏法…",
    "力度、时值、技法…",
    "Nuances, durée, jeu…"
  ],
  "덩, 쿵, 덕, 기덕…": [
    "Deong, Kung, Deok, Gideok…",
    "トン、クン、トク、キドク…",
    "Deong、Kung、Deok、Gideok…",
    "Deong, Kung, Deok, Gideok…"
  ],
  "일치하는 기호가 없습니다.": [
    "No matching symbols",
    "該当記号なし",
    "未找到符号",
    "Aucun signe trouvé"
  ],
  "기호 직접 입력": [
    "Custom symbol input",
    "記号を直接入力",
    "手动输入符号",
    "Signe personnalisé"
  ],
  "추가한 기호": ["Added marks", "追加記号", "已添加符号", "Signes ajoutés"],
  "좌": ["Left", "左", "左", "G."],
  "우": ["Right", "右", "右", "D."],
  "정간 전체": ["Whole cell", "マス全体", "整格", "Case entière"],
  "선택한 음": ["Selected note", "選択音", "所选音符", "Note sélectionnée"],
  "소박": ["Subdivision", "分割", "分拍", "Subdivision"],
  "첫 각에 장단 기호를 입력했습니다.": [
    "Rhythm marks added to first column.",
    "最初の列にリズム記号を追加しました。",
    "已在首列添加节奏符号。",
    "Rythme ajouté à la première colonne."
  ],
  "보조선 표시": ["Show guides", "ガイド表示", "显示参考线", "Afficher les repères"],
  "저장 실패": ["Save failed", "保存失敗", "保存失败", "Échec de l’enregistrement"],
  "이전 페이지": ["Previous page", "前のページ", "上一页", "Page précédente"],
  "다음 페이지": ["Next page", "次のページ", "下一页", "Page suivante"],
  "저장 재시도": ["Retry save", "保存を再試行", "重试保存", "Réessayer"],
  "저장됨": ["Saved", "保存済み", "已保存", "Enregistré"],
  "페이지 번호": ["Page number", "ページ番号", "页码", "Pagination"],
  "분박선 숨기기": [
    "Hide subdivision lines",
    "分割線を隠す",
    "隐藏分拍线",
    "Masquer les divisions"
  ],
  "분박선 표시": [
    "Show subdivision lines",
    "分割線を表示",
    "显示分拍线",
    "Afficher les divisions"
  ],
  "바로 입력": ["Quick input", "即時入力", "快速输入", "Saisie rapide"],
  "황종 또는 황 태 중": ["황종 or 황 태 중", "황종 または 황 태 중", "황종 或 황 태 중", "황종 ou 황 태 중"],
  "확정하고 다음 음으로": [
    "Confirm and advance",
    "確定して次へ",
    "确认并前进",
    "Valider et avancer"
  ],
  "크기": ["Size", "サイズ", "大小", "Taille"],
  "100%로 재설정": ["Reset to 100%", "100%に戻す", "重置为100%", "Rétablir 100 %"],
  "더 보기": ["More", "その他", "更多", "Plus"],
  "악보 형식 · 총보": [
    "Score type · Ensemble",
    "楽譜形式・総譜",
    "乐谱类型与总谱",
    "Type et ensemble"
  ],
  "페이지 데이터 복사 (JSON)": [
    "Copy page data (JSON)",
    "ページデータをコピー (JSON)",
    "复制页面数据 (JSON)",
    "Copier la page (JSON)"
  ],
  "페이지 데이터 불러오기 (JSON)": [
    "Import page data (JSON)",
    "ページデータを読込 (JSON)",
    "导入页面数据 (JSON)",
    "Importer la page (JSON)"
  ],
  "편집 도구 펼치기": [
    "Show editing tools",
    "編集ツールを開く",
    "展开编辑工具",
    "Afficher les outils"
  ],
  "편집 도구 접기": [
    "Hide editing tools",
    "編集ツールを閉じる",
    "收起编辑工具",
    "Masquer les outils"
  ],
  "악보 편집": ["Score editor", "楽譜編集", "乐谱编辑", "Éditeur"],
  "제목 없음": ["Untitled", "無題", "无标题", "Sans titre"],
  "듣기 · 황종 조율": ["Playback and tuning", "再生と調律", "播放与调音", "Lecture et accord"],
  "독주보": ["Solo", "独奏譜", "独奏谱", "Solo"],
  "이중주": ["Duet", "二重奏", "二重奏", "Duo"],
  "대금": ["Daegeum", "Daegeum", "Daegeum", "Daegeum"],
  "가야금": ["Gayageum", "Gayageum", "Gayageum", "Gayageum"],
  "삼중주": ["Trio", "三重奏", "三重奏", "Trio"],
  "해금": ["Haegeum", "Haegeum", "Haegeum", "Haegeum"],
  "관악 합주": ["Wind ensemble", "管楽合奏", "管乐合奏", "Ensemble à vent"],
  "향피리": ["Hyangpiri", "Hyangpiri", "Hyangpiri", "Hyangpiri"],
  "정악아쟁": [
    "Jeongak ajaeng",
    "Jeongak ajaeng",
    "Jeongak ajaeng",
    "Jeongak ajaeng"
  ],
  "현악 합주": ["String ensemble", "弦楽合奏", "弦乐合奏", "Ensemble à cordes"],
  "정악거문고": [
    "Jeongak geomungo",
    "Jeongak geomungo",
    "Jeongak geomungo",
    "Jeongak geomungo"
  ],
  "관현 합주": ["Mixed ensemble", "管弦合奏", "管弦合奏", "Ensemble mixte"],
  "악보 형식": ["Score type", "楽譜形式", "乐谱类型", "Type de partition"],
  "독주보 또는 총보를 선택하세요.": [
    "Choose solo or full score.",
    "独奏譜か総譜を選択します。",
    "请选择独奏谱或总谱。",
    "Choisissez une partition solo ou d’ensemble."
  ],
  "오른쪽부터 같은 박에 연주합니다.": [
    "Parts play together from the right.",
    "右から同じ拍で演奏します。",
    "从右侧起，同拍合奏。",
    "Les parties jouent ensemble en partant de la droite."
  ],
  "파트 추가": ["Add part", "パート追加", "添加声部", "Ajouter une partie"],
  "마지막 파트 빼기": [
    "Remove last part",
    "最終パート削除",
    "移除末尾声部",
    "Retirer la dernière partie"
  ],
  "정간과 대강은 공유하고, 음과 시김새는 파트마다 입력합니다.": [
    "Parts share cells and groups but have independent notes and ornaments.",
    "マスと拍のグループは共通で、音と装飾はパート別です。",
    "各声部共享网格和节拍分组，音符和装饰音分别输入。",
    "Grille et groupes communs, notes et ornements propres à chaque partie."
  ],
  "한글 HWPX": ["Hangul HWPX", "Hangul HWPX", "Hangul HWPX", "Hangul HWPX"],
  "모눈 원본": ["MONUN project", "MONUN原本", "MONUN源文件", "Projet MONUN"],
  "원본": ["Original", "原本", "原文件", "Original"],
  "표시": ["Show", "表示", "显示", "Afficher"],
  "64MB를 넘습니다. 범위를 줄여 주세요.": [
    "Over 64 MB. Select fewer pages.",
    "64 MBを超えています。範囲を狭めてください。",
    "超过64 MB，请缩小范围。",
    "Plus de 64 Mo. Réduisez la plage."
  ],
  "선택한 쪽에 재생할 음이나 장단이 없습니다.": [
    "No notes or rhythms on these pages.",
    "選択ページに音やリズムがありません。",
    "选定页面没有音符或节奏。",
    "Aucune note ni rythme sur ces pages."
  ],
  "취소했습니다.": ["Cancelled", "取り消しました。", "已取消。", "Annulé."],
  "페이지를 그리지 못했습니다. 해상도를 낮춰 주세요.": [
    "Cannot render page. Reduce resolution.",
    "描画できません。解像度を下げてください。",
    "渲染失败，请降低分辨率。",
    "Échec du rendu. Réduisez la résolution."
  ],
  "200MB를 넘습니다. 페이지 범위나 해상도를 줄여 주세요.": [
    "Over 200 MB. Reduce page count or resolution.",
    "200 MBを超えています。ページ数か解像度を下げてください。",
    "超过200 MB，请减少页数或降低分辨率。",
    "Plus de 200 Mo. Réduisez le nombre de pages ou la résolution."
  ],
  "현재 쪽": ["Current page", "現在のページ", "当前页", "Page actuelle"],
  "파일 준비 중": ["Preparing file", "ファイル準備中", "正在准备文件", "Préparation du fichier"],
  "저장 위치 선택": [
    "Choose save location",
    "保存先を選択",
    "选择保存位置",
    "Choisir la destination"
  ],
  "저장을 취소했습니다.": [
    "Save cancelled.",
    "保存を取り消しました。",
    "已取消保存。",
    "Enregistrement annulé."
  ],
  "내보낼 파트": ["Export part", "出力パート", "导出声部", "Partie à exporter"],
  "총보 전체": ["All parts", "総譜全体", "完整总谱", "Toutes les parties"],
  "범위 지정": ["Custom range", "範囲指定", "指定范围", "Plage"],
  "예) 1-3, 5": ["Example: 1-3, 5", "例：1-3, 5", "例如 1-3, 5", "Exemple : 1-3, 5"],
  "해상도": ["Resolution", "解像度", "分辨率", "Résolution"],
  "쪽 번호": ["Page numbers", "ページ番号", "页码", "Pagination"],
  "숨김": ["Hide", "非表示", "隐藏", "Masquer"],
  "배경 투명하게": ["Transparent background", "背景を透明にする", "透明背景", "Fond transparent"],
  "한글 문서에 각 쪽을 그림 한 장으로 넣습니다.": [
    "Each page becomes one image in the HWPX document.",
    "HWPXの各ページに画像を1枚ずつ配置します。",
    "每页以一张图片插入HWPX文档。",
    "Chaque page devient une image dans le document HWPX."
  ],
  "선택한 쪽과 연주 설정을 저장합니다. 내 문서에서 다시 열 수 있습니다.": [
    "Save selected pages and playback settings. Reopen from My scores.",
    "選択ページと再生設定を保存します。マイ楽譜から開けます。",
    "保存所选页面与播放设置，可在我的乐谱中重新打开。",
    "Pages et réglages de lecture enregistrés. Rouvrez le fichier dans Mes partitions."
  ],
  "저장된 연주 설정으로 만듭니다.": [
    "Uses saved playback settings.",
    "保存した再生設定を使用します。",
    "使用保存的播放设置。",
    "Utilise les réglages de lecture enregistrés."
  ],
  "정간선은 벡터로, 글자와 기호는 이미지로 저장합니다.": [
    "Grid lines are vectors. Text and symbols are images.",
    "グリッド線はベクター、文字と記号は画像で保存します。",
    "网格线保存为矢量，文本和符号保存为图像。",
    "Grille vectorielle, texte et signes en images."
  ],
  "원본 용지 크기를 유지한 인쇄용 PDF입니다.": [
    "Print PDF at original paper size.",
    "元の用紙サイズの印刷用PDFです。",
    "按原纸张大小生成打印用PDF。",
    "PDF à imprimer au format original."
  ],
  "원본 용지 비율을 유지합니다.": [
    "Keep original aspect ratio.",
    "用紙の縦横比を維持します。",
    "保持原始纸张比例。",
    "Conserve les proportions du papier."
  ],
  "여러 쪽은 ZIP 파일로 묶습니다.": [
    "Multiple pages are bundled in a ZIP file.",
    "複数ページはZIPにまとめます。",
    "多页合并为ZIP文件。",
    "Plusieurs pages sont regroupées dans un fichier ZIP."
  ],
  "미확정 음은 제외됩니다. 포함하려면 먼저 입력을 확정하세요.": [
    "Confirm pending notes first to include them.",
    "入力中の音を含めるには先に確定してください。",
    "请先确认正在输入的音符，否则不会导出。",
    "Validez les notes en cours pour les inclure."
  ],
  "중단": ["Stop", "中止", "停止", "Arrêter"],
  "준비 중": ["Preparing", "準備中", "准备中", "Préparation"],
  "행간 기호 편집": ["Edit gap mark", "列間記号を編集", "编辑列间符号", "Modifier le signe"],
  "행간 기호 입력": ["Insert gap mark", "列間記号を追加", "插入列间符号", "Insérer un signe"],
  "요성 물결선": ["Vibrato wave", "ビブラート波線", "颤音波线", "Onde de vibrato"],
  "길이": ["Length", "長さ", "长度", "Longueur"],
  "한 정간 줄이기": ["One cell shorter", "1マス短く", "缩短一格", "Une case de moins"],
  "한 정간 늘리기": ["One cell longer", "1マス長く", "延长一格", "Une case de plus"],
  "넣기": ["Insert", "挿入", "插入", "Insérer"],
  "율명과 소박": [
    "Pitches and subdivisions",
    "音名と分割",
    "音名与分拍",
    "Notes et subdivisions"
  ],
  "정간 설정과 음정": [
    "Cell settings and pitch",
    "マス設定と音高",
    "格设置与音高",
    "Cases et hauteur"
  ],
  "정간 설정에서 소박을 나누고 음정에서 음역과 율명을 선택합니다.": [
    "Divide the beat in Cell settings. Choose a register and note in Pitch.",
    "マス設定で拍を分け、音高で音域と音名を選びます。",
    "在格设置中细分节拍，在音高中选择音域和音名。",
    "Divisez le temps dans Cases, puis choisissez le registre et la note dans Hauteur."
  ],
  "장단 · 장구 고법": [
    "Rhythm and drum strokes",
    "リズムとチャング奏法",
    "节奏与长鼓打法",
    "Rythme et frappes de janggu"
  ],
  "음정 아래 장단에서 덩표, 쿵표, 덕표, 기덕표 등을 선택합니다. 자동일 때 빈칸에는 장단 기호가 들어가고 같은 자리에 다시 누르면 장단 기호가 바뀝니다. 음정이 있으면 오른쪽에 붙입니다. 기타 장단은 글꼴에서 이름을 추정한 기호입니다.":
      [
    "Choose a drum stroke below Pitch. Auto inserts or replaces strokes in empty cells and places them beside existing notes. Some names are inferred from the font.",
    "音高の下で打奏記号を選びます。自動では空のマスに挿入・置換し、音があれば右に置きます。",
    "在音高下方选择鼓点。自动模式会在空格中插入或替换鼓点，有音符时置于右侧。",
    "Choisissez une frappe sous Hauteur. En mode auto, elle remplace la frappe précédente ou se place à droite de la note."
  ],
  "시김새와 악상기호": [
    "Ornaments and expression",
    "装飾音と発想記号",
    "装饰音与表情记号",
    "Ornements et expression"
  ],
  "두 도구는 검색과 삽입 위치를 따로 기억합니다. 앞시김새와 뒷시김새는 시김새에서, 셈여림과 시가는 악상기호에서 찾으세요.": [
    "Each tool remembers its own search and position. Find grace notes in Ornaments and dynamics and durations in Expression.",
    "検索と位置は別々に記憶されます。前後の装飾は装飾音、強弱と音価は発想記号にあります。",
    "两个工具分别记住搜索和插入位置。前后装饰音在装饰音中，力度与时值在表情记号中。",
    "Chaque outil conserve sa recherche et sa position. Cherchez les agréments dans Ornements, les nuances et durées dans Expression."
  ],
  "요성표와 겹요성표": [
    "Single and double vibrato",
    "ビブラートと二重ビブラート",
    "颤音与双颤音",
    "Vibrato simple et double"
  ],
  "음을 누르고 시김새 → 율명 옆에서 기호를 고르세요. 정간 바깥에 넣으려면 시김새 → 행간에서 기호를 고른 다음 원하는 행간을 누르세요. Esc로 배치를 취소할 수 있습니다.":
      [
    "Select a note and choose a mark beside its pitch. To place it outside the grid, choose a gap and click the target. Esc cancels.",
    "音を選び、音名の横に記号を置きます。枠外なら列間を選んでクリックします。Escで取消。",
    "选择音符后在音名旁添加符号；也可选择列间并点击目标位置。按Esc取消。",
    "Sélectionnez la note puis le signe à placer à côté. Pour le placer entre les colonnes, cliquez dans l’espace choisi. Échap annule."
  ],
  "행간을 우클릭하거나 길게 눌러 기호를 고르고 넣기를 누르세요. 행간 문자 입력은 한 번 클릭하세요. 넣은 기호를 끌어서 옮기거나 클릭해서 기호와 크기를 바꾸거나 삭제하세요.":
      [
    "Right-click or hold a gap to insert a mark. Click to enter text. Drag a mark to move it or click to edit or delete.",
    "列間を右クリックか長押しして記号を挿入します。クリックで文字入力、記号はドラッグで移動できます。",
    "右键或长按列间插入符号，单击输入文字。拖动符号可移动，点击可编辑或删除。",
    "Clic droit ou appui long entre les colonnes pour insérer un signe. Cliquez pour écrire. Glissez le signe pour le déplacer, cliquez pour le modifier ou le supprimer."
  ],
  "시김새 → 행간 → 요성 물결선 그리기에서 행간을 따라 위아래로 끌면 여러 정간에 걸쳐 선이 그려집니다. 물결선을 누르면 길이를 조절할 수 있습니다.":
      [
    "Choose Draw vibrato wave under Ornaments and drag vertically along a gap. Click the wave to change its length.",
    "装飾音で波線を選び、列間を上下にドラッグします。クリックで長さを変えます。",
    "在装饰音中选颤音波线，在列间上下拖动，点击可调整长度。",
    "Choisissez le vibrato dans Ornements. Tracez-le verticalement entre les colonnes et cliquez pour régler sa longueur."
  ],
  "음역 선택": ["Choose register", "音域を選ぶ", "选择音域", "Choisir le registre"],
  "배탁성, 탁성, 중성, 청성, 중청성 순서입니다. 하배황종과 하배황은 㣴, 중청태는 㳲, 청협종은 浹으로 표시됩니다. 중려와 청태주를 따로 넣을 때는 중 청태처럼 띄어 쓰세요.":
      [
    "Registers run from low to high. Separate adjacent Korean pitch names with a space.",
    "低音から高音の順です。音名を区別するには「중 청태」のように空白を入れます。",
    "音域由低到高排列。输入不同音名时请加空格，如“중 청태”。",
    "Les registres vont du grave à l’aigu. Séparez les noms coréens par une espace, par exemple « 중 청태 »."
  ],
  "한글로 입력하기": ["Enter Korean notes", "ハングル入力", "韩文输入", "Saisie en coréen"],
  "바로 입력을 켜고 정간을 클릭하세요. 황 또는 황종을 입력하면 黃으로 미리 보입니다. Enter로 확정한 뒤 다음 음을 입력하세요.": [
    "Enable quick input and click a cell. Enter 황 or 황종 to preview 黃. Press Enter to confirm.",
    "即時入力でマスを選び、황または황종を入力すると黃が表示されます。Enterで確定します。",
    "开启快速输入并点击格子，输入황或황종可预览黃，按Enter确认。",
    "En saisie rapide, cliquez sur une case, tapez 황 ou 황종 pour afficher 黃 et validez avec Entrée."
  ],
  "여러 음을 한 번에 입력하기": [
    "Enter several notes",
    "複数音を一括入力",
    "一次输入多个音符",
    "Saisie de plusieurs notes"
  ],
  "음정 아래 음표와 가로줄 아이콘으로 여러 음 모아 입력을 켭니다. 3소박 중 한 칸에 황 태를 입력하면 각각 1/6박, 황 태 중을 입력하면 각각 1/9박이 됩니다.":
      [
    "Enable multiple notes under Pitch. In one third of a beat, two notes each last 1/6 and three each last 1/9.",
    "音高で複数入力を選びます。1/3拍に2音なら各1/6拍、3音なら各1/9拍です。",
    "开启多音输入。在1/3拍中输入两个音各占1/6拍，三个音各占1/9拍。",
    "Activez la saisie multiple. Dans un tiers de temps, deux notes durent chacune 1/6 de temps et trois notes 1/9."
  ],
  "네 음의 길이 정하기": [
    "Duration of four notes",
    "4音の長さ",
    "四个音的时值",
    "Durée de quatre notes"
  ],
  "네 음을 한꺼번에 입력하면 한 정간의 기본 소박을 먼저 고르고 음을 묶습니다. 3소박에서 黃 │ 太 仲 │ 林을 선택하면 둘째 소박만 둘로 나뉩니다.":
      [
    "Select a base division and group four notes. In three subdivisions, grouping 1 + 2 + 1 splits only the middle subdivision.",
    "基本の分割を選びます。3分割で1＋2＋1なら中央だけが2分割されます。",
    "先选择基本分拍。三等分时选1＋2＋1，只会平分中间的分拍。",
    "Choisissez la division de base. Avec trois subdivisions, 1 + 2 + 1 partage uniquement celle du milieu."
  ],
  "시김새 넣기": ["Insert ornaments", "装飾音の挿入", "添加装饰音", "Insérer des ornements"],
  "음을 선택하고 시김새 이름을 검색한 뒤 기호를 누르세요. 추가한 기호의 위치와 크기를 따로 조절할 수 있습니다.": [
    "Select the note, search for the ornament and click its symbol.",
    "音を選び装飾音を検索して記号を押します。位置と大きさを微調整できます。",
    "选择音符，搜索并点击装饰音符号，可调整位置和大小。",
    "Sélectionnez la note, cherchez un ornement et cliquez dessus. Ajustez sa taille et sa position."
  ],
  "다음 칸으로 자동 이동": [
    "Advance automatically",
    "次のマスへ自動移動",
    "自动前进",
    "Avance automatique"
  ],
  "율명 버튼으로 연속 입력하려면 음정 아래 오른쪽 화살표(⇥)를 누르세요. 각 음에 시김새를 바로 넣으려면 꺼 두세요.": [
    "Use the right arrow below Pitch to advance after entering each note.",
    "音高の右矢印で次へ進みます。装飾音を続けて入れる場合はオフにします。",
    "使用音高下的右箭头自动前进。如需立即添加装饰音，请关闭此选项。",
    "Activez la flèche sous Hauteur pour avancer après chaque note. Désactivez-la pour ajouter les ornements."
  ],
  "악보 구성과 대강": [
    "Layout and beat groups",
    "配置と拍のグループ",
    "布局与节拍分组",
    "Disposition et groupes"
  ],
  "내보내기와 원본 열기": [
    "Export and reopen",
    "書き出しと再読込",
    "导出与重新打开",
    "Exporter et rouvrir"
  ],
  "더 보기 → 내보내기에서 PDF, 한글(HWPX), PNG, JPG, SVG, MIDI, WAV, 모눈 원본을 저장하세요. 이미지는 여러 쪽을 ZIP으로 묶습니다. 한글은 쪽별 그림 문서입니다. .monun은 내 문서의 원본 열기 버튼으로 새 사본을 만듭니다.":
      [
    "Use More then Export for PDF, HWPX, PNG, JPG, SVG, MIDI or WAV. Choose MONUN to keep editing.",
    "その他からPDF、HWPX、PNG、JPG、SVG、MIDI、WAVに書き出せます。再編集にはMONUN形式を選びます。",
    "在更多菜单中导出PDF、HWPX、PNG、JPG、SVG、MIDI或WAV。继续编辑请选择MONUN格式。",
    "Dans Plus, exportez en PDF, HWPX, PNG, JPG, SVG, MIDI ou WAV. Choisissez MONUN pour pouvoir modifier la partition."
  ],
  "오류 제보와 기능 제안": [
    "Report bugs or suggest features",
    "不具合報告と機能提案",
    "错误反馈和功能建议",
    "Bugs et suggestions"
  ],
  "도움말 상단의 제보 버튼에서 내용을 확인하고 메일 앱으로 전송하세요. 화면을 첨부하면 초안을 저장하여 지원하는 메일 앱에서 보낼 수 있습니다.":
      [
    "Open the report form in Help. Review the message and send it from your email app.",
    "ヘルプから報告内容を確認し、メールで送信します。画像付きなら下書きを保存します。",
    "在帮助中检查反馈内容，再用邮件应用发送。含截图时请保存草稿。",
    "Vérifiez le rapport dans Aide puis envoyez-le par courriel. Pour joindre une image, enregistrez un brouillon."
  ],
  "창을 끌거나 ‘위치 찍기’를 누르고 지면을 클릭하세요. 방향키로 0.25 mm씩, Shift와 함께 2 mm씩 움직입니다. ‘위치와 크기’에서는 mm로 입력합니다. 고정한 악곡명은 고정을 해제하면 옮길 수 있습니다.":
      [
    "Drag the box or choose a target position on the page. Use position and size for precise placement.",
    "枠をドラッグするか移動先をクリックします。矢印で0.25 mm、Shift併用で2 mm動きます。",
    "拖动文本框或点击定位。方向键每次移动0.25毫米，按住Shift移动2毫米。",
    "Glissez le cadre ou cliquez sur sa destination. Les flèches déplacent de 0,25 mm ou de 2 mm avec Maj."
  ],
  "한 장에 여러 줄 배치": [
    "Several lines per page",
    "ページに複数行を配置",
    "一页多行",
    "Plusieurs lignes par page"
  ],
  "줄 배치에서 10박, 6박, 4박을 누르면 자동으로 2줄, 3줄, 4줄이 됩니다. 아래 단추로 줄 수를 바꿀 수 있습니다. 각 줄은 오른쪽에서 왼쪽으로 진행합니다. 한 쪽에 이미 써 둔 음이 있으면 적용 전 삭제 안내를 확인하세요.":
      [
    "Selecting 10, 6 or 4 beats gives 2, 3 or 4 lines. Adjust manually below. Read each line from right to left. Check deletion warnings before applying.",
    "10・6・4拍はそれぞれ2・3・4行です。各行は右から左へ読みます。適用前に削除警告を確認します。",
    "10、6、4拍分别排2、3、4行。每行从右向左。应用前请检查删除提示。",
    "10, 6 ou 4 temps donnent 2, 3 ou 4 lignes. Lecture de droite à gauche. Vérifiez les avertissements avant de valider."
  ],
  "화면 크기와 페이지": ["Zoom and pages", "ズームとページ", "缩放与页面", "Zoom et pages"],
  "하단에서 페이지를 넘기거나 추가하세요. 크기 슬라이더는 화면만 확대하거나 축소합니다. 상단 숫자 아이콘으로 페이지 번호를 켜고 끕니다.":
      [
    "Use the bottom controls to add or turn pages. Zoom affects only the display. Toggle page numbers at the top.",
    "下部でページを追加・移動します。ズームは画面のみ。上部でページ番号を切り替えます。",
    "底部可翻页或添加页面，缩放仅影响显示。顶部可切换页码。",
    "Ajoutez ou tournez les pages en bas. Le zoom agit sur l’écran uniquement. Activez la pagination en haut."
  ],
  "여백 손잡이": ["Margin handles", "余白ハンドル", "边距控制点", "Poignées de marge"],
  "정간 영역을 선택하고 초록색 손잡이를 끌어 위아래 여백과 첫 행 앞 여백을 조절하세요. 자동 맞춤을 켜면 위아래 높이가 비슷할 때 같은 높이로 맞춰집니다. Option 키를 누르고 끌면 자유롭게 움직입니다.":
      [
    "Drag green handles to adjust margins. Snapping matches similar top and bottom margins. Hold Option to move freely.",
    "緑のハンドルで余白を調整します。吸着で上下を揃え、Optionで自由に動かせます。",
    "用绿色控制点调整边距。吸附可对齐上下边距，按Option自由移动。",
    "Réglez les marges avec les poignées vertes. Le magnétisme égalise les marges proches. Option permet le déplacement libre."
  ],
  "악보 구성 → 창에서 악곡명란 · 구분선 고정을 켜세요. 악보 제목이 오른쪽 세로쓰기 칸에 들어갑니다. 제목을 클릭해 문구와 서식을 바꾸거나 세로선의 양방향 화살표를 좌우로 끌어 악곡명 칸의 너비를 조절하세요. 위아래 여백과 줄 사이 여백은 구분선에서 끝납니다.":
      [
    "Lock the title and divider under Layout. Click the vertical title to edit it. Drag the divider to resize the title area.",
    "配置で曲名欄を固定し、右側の縦書きタイトルをクリックして編集します。区切り線で幅を調整します。",
    "在布局中锁定曲名栏，点击右侧竖排标题编辑，拖动分隔线调整宽度。",
    "Verrouillez le titre dans la disposition. Cliquez sur le titre vertical à droite pour le modifier. Déplacez le séparateur pour régler la largeur."
  ],
  "한 각의 박 수와 줄 배치": [
    "Beats per column and line layout",
    "1列の拍数と行配置",
    "每列拍数与行布局",
    "Temps par colonne et lignes"
  ],
  "한 각은 위에서 아래로 읽는 세로 한 열입니다. 한 줄은 오른쪽에서 왼쪽으로 진행하고, 다음 줄은 다시 오른쪽에서 시작합니다. 새 악보 설정에서 한 각의 정간 수와 한 줄의 각 수를 정하세요.":
      [
    "Read each column from top to bottom and each line from right to left. Set cells per column and columns per line when creating a score.",
    "各列は上から下へ、行は右から左へ読みます。作成時に列のマス数と行の列数を決めます。",
    "每列从上到下，每行从右到左。新建时设置每列格数和每行列数。",
    "Lisez chaque colonne de haut en bas et chaque ligne de droite à gauche. Fixez les cases par colonne et les colonnes par ligne à la création."
  ],
  "자동 배치와 줄 사이 여백": [
    "Automatic layout and line spacing",
    "自動配置と行間",
    "自动布局和行间距",
    "Disposition automatique et interligne"
  ],
  "악보 구성 → 줄 배치에서 자동을 누르면 1~4박은 4줄, 5~6박은 3줄, 7~10박은 2줄, 11박 이상은 1줄이 됩니다. 1~4줄 중 직접 고를 수도 있습니다. 여러 줄일 때는 줄 사이 여백을 조절하거나 빈칸에 글을 넣을 수 있습니다.":
      [
    "Auto uses four lines for 1–4 beats, three for 5–6, two for 7–10 and one for 11 or more. Adjust the spacing or insert text between lines.",
    "1～4拍は4行、5～6拍は3行、7～10拍は2行、11拍以上は1行です。行間に文字を置けます。",
    "1至4拍排4行，5至6拍排3行，7至10拍排2行，11拍以上排1行。行间可添加文字。",
    "Le mode auto affiche 4 lignes pour 1 à 4 temps, 3 pour 5 à 6, 2 pour 7 à 10 et 1 à partir de 11. Ajoutez du texte entre les lignes."
  ],
  "5각씩 10장단 배치하기": [
    "Ten cycles in two lines",
    "5列ずつ10周期を配置",
    "每行5列，共10个周期",
    "Dix cycles sur deux lignes"
  ],
  "한 각의 정간 수를 6으로, 한 줄의 각 수를 5로 정합니다. 악보 구성 → 줄 배치에서 2줄을 선택하면 1~5장단은 윗줄, 6~10장단은 아랫줄에 들어갑니다.":
      [
    "Choose six cells per column, five columns per line and two lines. Cycles 1–5 appear above cycles 6–10.",
    "1列6マス、1行5列、2行にします。上段は1～5、下段は6～10周期です。",
    "每列6格，每行5列，共2行。上行为第1至5周期，下行为第6至10周期。",
    "Réglez 6 cases par colonne, 5 colonnes par ligne et 2 lignes. Les cycles 1 à 5 sont en haut, 6 à 10 en bas."
  ],
  "첫 각에 장단 기호 넣기": [
    "Add rhythm to first column",
    "最初の列にリズムを追加",
    "在首列添加节奏",
    "Rythme de la première colonne"
  ],
  "악보 구성 → 장단 → 장단 추가를 누르세요. 현재 페이지 맨 위 오른쪽에 기호 전용 각이 하나 생깁니다. 장단 기호 입력 또는 각 안의 정간을 누르고 기호를 고르세요. 입력할 때마다 다음 박으로 넘어갑니다. 적용을 누르면 저장됩니다.":
      [
    "In Layout, select Rhythm then Add rhythm. Choose a stroke for each beat of the first column.",
    "配置でリズムを追加し、最初の列で拍ごとに記号を選んで適用します。",
    "在布局中添加节奏，逐拍选择首列的符号，点击应用。",
    "Ajoutez un rythme dans la disposition. Choisissez les frappes de la première colonne puis appliquez."
  ],
  "악보 구성 설정 접기": [
    "Collapse layout settings",
    "配置設定を折りたたむ",
    "折叠布局设置",
    "Replier les réglages"
  ],
  "제목이나 화살표를 누르면 해당 항목을 접거나 펼칩니다. 악보 구성 설정 오른쪽의 두 버튼으로 모두 접거나 모두 펼칠 수 있습니다.": [
    "Click a heading or arrow to open or close a section. Use the top controls to expand or collapse all.",
    "見出しか矢印で開閉し、上部のボタンで全体を開閉します。",
    "点击标题或箭头展开或折叠。顶部按钮可全部展开或折叠。",
    "Cliquez sur le titre ou la flèche pour ouvrir ou fermer une section. Les boutons du haut agissent sur toutes les sections."
  ],
  "정간 크기와 위치": [
    "Grid size and position",
    "グリッドのサイズと位置",
    "网格大小与位置",
    "Taille et position de la grille"
  ],
  "새 악보 설정에서 미리보기를 눌러 악보 구성을 여세요. 정간 영역과 텍스트는 안쪽을 끌어 옮깁니다. 양옆 손잡이로 너비를, 위아래 손잡이로 높이를 조절하세요. 모서리는 자유롭게 조절하고 Shift를 누른 채 끌면 가로세로 비율이 유지됩니다.":
      [
    "Open Layout from the new score preview. Drag the grid and text inside the printable area.",
    "新規楽譜のプレビューで配置を開きます。内側で移動、辺で拡大縮小、Shiftと角で縦横比を維持します。",
    "从新建乐谱的预览进入布局。拖动内部移动，拖动边缘缩放，按Shift拖动角点保持比例。",
    "Ouvrez la disposition depuis l’aperçu. Glissez à l’intérieur pour déplacer, sur un bord pour redimensionner. Maj sur un coin conserve les proportions."
  ],
  "대강 나누기": ["Divide beat groups", "拍のグループを分割", "划分节拍组", "Diviser les groupes"],
  "＋와 −로 대강 수를 정하고 갈색 손잡이를 위아래로 끌어 경계를 옮기세요. 각 줄에 같은 대강이 적용되며 첫 각 오른쪽의 빈칸은 나누지 않습니다. 20정간에서 6·4·4·6으로 나누려면 6, 10, 14번째 정간 뒤에 선을 둡니다.":
      [
    "Use + and − to change group count. Drag the brown handles or enter group sizes directly.",
    "＋と−でグループ数を選び、茶色のハンドルで境界を移動します。20マスを6・4・4・6にするには6、10、14の後で区切ります。",
    "用＋和−设置组数，拖动棕色控制点调整分界。20格按6、4、4、6分组时，在第6、10、14格后分隔。",
    "Utilisez + et − puis déplacez les poignées brunes. Pour répartir 20 cases en 6, 4, 4 et 6, séparez après les cases 6, 10 et 14."
  ],
  "보조선과 대칭": ["Guides and symmetry", "ガイドと反転", "参考线与镜像", "Repères et symétrie"],
  "자동 맞춤을 켜면 다른 영역의 가장자리와 중심에 맞춰집니다. 좌우 대칭 복제는 원본을 남기고 반대편에 사본을 만듭니다.": [
    "Snap to edges and centers. Hold Option to temporarily disable snapping.",
    "端と中心に吸着します。左右反転複製では原本を残します。",
    "可吸附到边缘和中心。水平镜像复制会保留原件。",
    "Alignez sur les bords et les centres. La copie miroir conserve l’original."
  ],
  "첫 행과 위아래 여백": [
    "First column and margins",
    "最初の列と余白",
    "首列与边距",
    "Première colonne et marges"
  ],
  "악보 구성에서 정간 영역을 선택하고 첫 행 앞 여백과 위아래 높이를 조절하세요. 편집 중에는 악보 구성 → 행간과 여백에서 조절합니다. 페이지 번호는 편집 화면에서 현재 쪽만 켜고 끌 수 있습니다.":
      [
    "Select the grid area to adjust top, bottom and first column margins.",
    "グリッドを選び、上下と最初の列の余白を調整します。",
    "选择网格并调整上下边距和首列前边距。",
    "Sélectionnez la grille puis ajustez les marges haute, basse et initiale."
  ],
  "악보 위에 텍스트 배치": [
    "Place text on the score",
    "楽譜に文字を置く",
    "在乐谱中放置文本",
    "Placer du texte"
  ],
  "악보 구성에서 텍스트 입력은 오른쪽 세로쓰기로 시작합니다. 위치와 크기를 지정해 텍스트 입력을 선택하면 악보 위를 누르거나 드래그할 수 있습니다. 가로로 넓게 그리면 가로쓰기, 세로로 길게 그리면 세로쓰기가 됩니다. 편집 중 텍스트 잠금을 켜면 글 아래의 정간을 선택할 수 있습니다.":
      [
    "Text starts vertically at the right. Set the position and size before typing.",
    "右側の縦書きから始まります。位置とサイズを決めて入力します。",
    "默认从右侧竖排。先指定位置和大小，再输入文字。",
    "Le texte commence à droite, verticalement. Définissez sa position et sa taille avant de saisir."
  ],
  "가사와 기호 공간": [
    "Space for lyrics and symbols",
    "歌詞と記号の間隔",
    "歌词与符号的空间",
    "Espace pour paroles et signes"
  ],
  "악보 구성 → 행간과 여백에서 행간 너비를 정하세요. 특정 각만 넓힐 때는 각별 행간 너비를 이용하세요.": [
    "Adjust column gaps under Layout and spacing. Leave enough room for lyrics and symbols.",
    "列間隔を調整し歌詞や記号の場所を確保します。",
    "调整列间距，为歌词和符号留出空间。",
    "Élargissez les espaces entre colonnes pour les paroles et les signes."
  ],
  "가사와 주석": ["Lyrics and comments", "歌詞と注釈", "歌词与注释", "Paroles et annotations"],
  "텍스트 입력으로 만든 문구는 정간과 별개로 움직입니다. 기존 문구를 열고 복제 및 순서에서 독립 텍스트로 복제하면 원본은 그대로 남고 편집 중인 서식과 내용이 복사됩니다. 겹친 문구는 맨 앞이나 맨 뒤로 보내세요.":
      [
    "Text moves independently of the grid. Duplicate text to keep the original unchanged. Use layer order to move overlapping text forward or back.",
    "文字はマスと独立しています。複製すると原本が残ります。重なる場合は前後の順序を変えます。",
    "文字独立于网格。复制时保留原件，重叠时可调整前后顺序。",
    "Le texte se déplace indépendamment de la grille. Dupliquez pour garder l’original. Ajustez l’ordre des textes superposés."
  ],
  "빈 곳에 쓰기와 이동": [
    "Write and move text",
    "空白に書き込み移動",
    "在空白处输入和移动",
    "Écrire et déplacer"
  ],
  "위아래 여백이나 행간, 정간 영역 밖의 빈 지면을 누르세요. 텍스트 이동을 켜면 갈색 영역을 끌어 자동 맞춤 없이 이동할 수 있습니다. 이동을 끄면 클릭으로 문구를 편집합니다.":
      [
    "Click an empty margin or gap. Enable Move text and drag the box.",
    "余白か列間を押し、文字移動をオンにして枠をドラッグします。",
    "点击空白边距或列间，开启移动文本并拖动文本框。",
    "Cliquez dans une marge ou un espace vide. Activez Déplacer le texte puis glissez le cadre."
  ],
  "텍스트 보조선과 자동 맞춤": [
    "Text guides and snapping",
    "文字ガイドと吸着",
    "文字参考线与吸附",
    "Repères et magnétisme"
  ],
  "문구를 끌면 갈색 테두리와 지면 보조선이 나타납니다. 붉은색 선은 가까운 정렬 기준입니다. 텍스트 입력 옆 격자 아이콘에서 보조선과 자동 맞춤을 따로 켜거나 끄세요. Option 키를 누르고 끌면 자동 맞춤을 잠시 해제합니다.":
      [
    "Drag text to show guides. Red lines show nearby alignment targets. Hold Option to move freely.",
    "文字をドラッグするとガイドが表示されます。赤線は吸着位置です。Optionで自由に移動します。",
    "拖动文字时显示参考线，红线表示吸附位置。按Option自由移动。",
    "Glissez le texte pour afficher les repères. Les lignes rouges indiquent les alignements. Option permet le déplacement libre."
  ],
  "곡명과 가사 넣기": [
    "Add titles and lyrics",
    "曲名と歌詞の追加",
    "添加曲名和歌词",
    "Titres et paroles"
  ],
  "텍스트 입력을 누르거나 행간의 빈 곳을 클릭하세요. 악보 구성에서는 텍스트를 두 번 클릭하고, 편집 화면에서는 한 번 클릭해 고칩니다.":
      [
    "Choose Add text or click an empty gap. In Layout, double-click text to edit it.",
    "テキスト追加か空の列間を押します。配置ではダブルクリックで編集します。",
    "点击添加文本或空白列间。在布局中双击编辑。",
    "Cliquez sur Ajouter du texte ou dans un espace vide. Dans la disposition, double-cliquez pour modifier."
  ],
  "글꼴과 색상": ["Font and color", "フォントと色", "字体和颜色", "Police et couleur"],
  "하나의 텍스트 전체에 서식이 적용됩니다. 일부 글자에만 다른 색을 쓰려면 별도 텍스트로 추가하세요. 스포이트 아이콘으로 색상 코드를 입력할 수 있습니다.":
      [
    "Formatting applies to the entire box. Use separate boxes for different colors.",
    "書式は枠全体に適用します。色を変える部分は別の枠にします。",
    "格式应用于整个文本框。不同颜色的文字请使用单独的文本框。",
    "Le style s’applique au cadre entier. Utilisez des cadres distincts pour des couleurs différentes."
  ],
  "강조와 하이라이트": [
    "Emphasis and highlight",
    "強調とハイライト",
    "强调和高亮",
    "Emphase et surlignage"
  ],
  "굵게, 기울임, 밑줄, 취소선을 조합하세요. 하이라이트의 금지 표시를 누르면 배경색이 사라집니다.": [
    "Combine bold, italic, underline and strike. Highlight sets a background behind text.",
    "太字・斜体・下線・取り消し線を組み合わせます。禁止記号で背景色を解除します。",
    "可组合粗体、斜体、下划线和删除线。点击禁止符号清除高亮。",
    "Combinez gras, italique, souligné et barré. Le symbole d’interdiction retire le surlignage."
  ],
  "비틀기와 회전": ["Skew and rotation", "傾きと回転", "倾斜和旋转", "Inclinaison et rotation"],
  "비틀기는 글자를 좌우로 기울이고 회전은 문구 전체를 돌립니다. 글자가 너무 작아지면 위치와 영역 크기에서 너비나 높이를 늘리세요.": [
    "Skew tilts the letters. Rotation turns the whole box.",
    "傾きは文字を傾け、回転は枠全体を回します。文字が小さければ枠を広げます。",
    "倾斜作用于字符，旋转作用于整个文本框。文字太小时请放大文本框。",
    "L’inclinaison agit sur les lettres, la rotation sur tout le cadre. Agrandissez-le si le texte est trop petit."
  ],
  "줄바꿈하면 왼쪽에 새 열이 생깁니다. 세로쓰기에서는 밑줄이 글자 왼편의 세로선으로 표시됩니다.": [
    "A line break starts a new column on the left in vertical text.",
    "縦書きでは改行で左に列を追加し、下線も文字の左に表示します。",
    "竖排时换行会在左侧添加新列，下划线显示在文字左侧。",
    "En écriture verticale, le retour ajoute une colonne à gauche. Le soulignement apparaît à gauche des lettres."
  ],
  "재생과 조율": ["Playback and tuning", "再生と調律", "播放与调音", "Lecture et accord"],
  "총보와 파트보": [
    "Full score and parts",
    "総譜とパート譜",
    "总谱与分谱",
    "Partition et parties"
  ],
  "악보 형식에서 2~6파트를 고릅니다. 각 파트를 눌러 음을 입력하세요. 듣기에서는 함께 듣거나 한 파트만 고르고, 내보내기에서는 총보 전체 또는 파트보를 선택하세요.":
      [
    "Select two to six parts. Click each part to enter notes. Play or export the full score or a single part.",
    "2～6パートを選び、各パートに音を入力します。全体またはパート別に再生・出力できます。",
    "选择2至6个声部，逐一输入音符，可合奏或单独播放和导出。",
    "Choisissez 2 à 6 parties et saisissez les notes de chacune. Écoutez ou exportez ensemble ou séparément."
  ],
  "악보 재생": ["Play a score", "楽譜の再生", "播放乐谱", "Lire la partition"],
  "상단 ▶에서 전체, 현재 쪽, 선택한 정간부터 끝까지, 현재 각을 고릅니다. 입력 중인 음은 Enter로 확정하세요. 1분에 지나가는 정간 수로 빠르기를 정합니다.":
      [
    "Choose all pages, the current page, the selection to the end or the current column. Confirm notes with Enter. Tempo is in cells per minute.",
    "全体、現在ページ、選択マスから最後まで、現在の列から選びます。Enterで音を確定します。速さは毎分のマス数です。",
    "可选全部、当前页、从所选格到结尾或当前列。按Enter确认音符。速度以每分钟格数表示。",
    "Choisissez tout, la page, la fin depuis la sélection ou la colonne. Validez avec Entrée. Le tempo se règle en cases par minute."
  ],
  "황종 조율": ["Tune Hwangjong", "黄鐘の調律", "黄钟调音", "Accorder Hwangjong"],
  "향악 E♭4와 아악·당악 C4는 A4=440 Hz 기준입니다. 반음 단추 또는 80~880 Hz 직접 입력으로 바꾼 뒤 황종 듣기로 비교하세요. 설정 적용을 누르면 문서에 저장됩니다. 율명 간격은 12평균율입니다.":
      [
    "E♭4 and C4 use A4 = 440 Hz. Adjust by semitones or enter 80–880 Hz. Listen and apply to save. Pitches use equal temperament.",
    "E♭4とC4はA4＝440 Hz基準。半音ずつ、または80～880 Hzで調整し、試聴後に適用します。十二平均律です。",
    "E♭4和C4以A4＝440 Hz为基准。可按半音或输入80至880 Hz调节，试听后应用。采用十二平均律。",
    "E♭4 et C4 se réfèrent au la à 440 Hz. Ajustez par demi-tons ou entre 80 et 880 Hz, écoutez puis appliquez. Tempérament égal."
  ],
  "분박 모양과 각별 장단": [
    "Beat patterns and column rhythm",
    "分割パターンと列別リズム",
    "分拍模式与各列节奏",
    "Motifs et rythme par colonne"
  ],
  "왼쪽 정간 설정에서 2분박·3분박 기보 예를 선택하세요. 숫자는 음의 순서이고 가로줄은 앞 음의 연장입니다. 각별 장단에서 한 각에 적용할 대강의 길이를 3+2+2+3처럼 입력합니다. 지면의 정간 수 안에서 조절합니다.":
      [
    "Choose a duple or triple pattern. Numbers show note order and bars extend notes. Enter groups such as 3+2+2+3 within the column length.",
    "2・3分割を選びます。数字は音の順、横線は延音です。列の長さに合わせて3+2+2+3のように入力します。",
    "选择二或三等分。数字表示音符顺序，横线延长前音。按列长输入分组，如3+2+2+3。",
    "Choisissez deux ou trois divisions. Les chiffres indiquent l’ordre, le trait prolonge la note. Saisissez par exemple 3+2+2+3 dans la limite de la colonne."
  ],
  "장구와 요성": ["Drums and vibrato", "チャングとビブラート", "长鼓和颤音", "Janggu et vibrato"],
  "첫 장단 열의 타점을 각마다 반복합니다. 짧은 각에서는 남는 박을 건너뜁니다. 빈칸은 무음이며 －는 앞 음을 잇습니다. 요성·겹요성은 음높이 흔들기로 근사합니다. 다른 시김새는 눈으로만 표시됩니다.":
      [
    "First column strokes repeat in each column. Extra beats are skipped. Blank cells are silent. A dash sustains the note. Vibrato is approximated. Other ornaments are visual only.",
    "最初の列の打点を繰り返し、余分な拍は飛ばします。空白は休止、横線は延音です。ビブラート以外の装飾は表示のみです。",
    "各列重复首列鼓点，多余拍跳过。空格静音，横线延音。颤音近似播放，其他装饰音仅显示。",
    "Les frappes se répètent sans les temps excédentaires. Une case vide marque un silence, un trait prolonge la note. Seul le vibrato est simulé."
  ],
  "WAV와 MIDI": ["WAV and MIDI", "WAV・MIDI", "WAV与MIDI", "WAV et MIDI"],
  "WAV는 들리는 음색을 담습니다. 한 번에 15분까지 만들 수 있습니다. MIDI는 표준 악기 번호, 음표, 장구용 타악기 채널, 빠르기와 조율 정보를 담고 요성은 생략합니다.":
      [
    "WAV preserves sound for up to 15 minutes. MIDI stores instruments, notes, percussion, tempo and tuning without vibrato.",
    "WAVは音色を保ち最大15分です。MIDIには楽器、音符、打楽器、テンポと調律が入り、ビブラートは省略されます。",
    "WAV保留音色，最长15分钟。MIDI包含乐器、音符、打击乐、速度和调音，不含颤音。",
    "Le WAV conserve le timbre pendant 15 minutes maximum. Le MIDI inclut instruments, notes, percussion, tempo et accord sans vibrato."
  ],
  "녹음 출처": ["Recording credits", "録音クレジット", "录音来源", "Crédits audio"],
  "국립국악원 〈국악기 디지털 음원〉 단음 · 공공누리 제1유형. 12개 음색과 장구에 사용한 원본 및 편집 내역은 듣기 → 음원 출처에서 확인하세요.":
      [
    "National Gugak Center recordings under KOGL Type 1. See sound credits for details on the twelve instruments and drum.",
    "国立国楽院の音源、KOGL第1類。12楽器とチャングの詳細は音源情報を参照してください。",
    "国立国乐院采样，KOGL第1类。12种乐器和长鼓的详情见音源信息。",
    "Enregistrements du National Gugak Center, KOGL type 1. Les crédits détaillent les douze instruments et le janggu."
  ],
  "문서 관리": ["Manage scores", "楽譜管理", "乐谱管理", "Gestion des partitions"],
  "도움말 오른쪽의 모눈 설정에서 백, 묵, 소목 또는 시스템 설정을 고르세요. 인쇄는 흰 용지로 표시됩니다.": [
    "Choose a light, dark, ivory or system theme in settings. Printing uses white paper.",
    "設定でテーマを選びます。印刷は白地です。",
    "在设置中选择主题。打印使用白色背景。",
    "Choisissez le thème dans Réglages. Le papier reste blanc à l’impression."
  ],
  "저장과 백업": [
    "Save and backup",
    "保存とバックアップ",
    "保存与备份",
    "Enregistrement et sauvegarde"
  ],
  "기기에 자동 저장됩니다. 편집을 끝낼 때 ‘저장 안 함’을 고르면 마지막 직접 저장 시점으로 돌아갑니다. 직접 저장한 적이 없으면 열었을 때로 돌아갑니다.":
      [
    "Scores save automatically on this device. Discard restores the last manual save or the state when opened.",
    "端末に自動保存します。保存しない場合、最後の手動保存時か開いた時に戻ります。",
    "自动保存到本机。选择不保存时恢复至上次手动保存或打开时的状态。",
    "Enregistrement local automatique. Ignorer restaure le dernier enregistrement manuel ou la version ouverte."
  ],
  "페이지 불러오기": ["Import a page", "ページ読込", "导入页面", "Importer une page"],
  "편집 화면에서 페이지 데이터 불러오기를 누르고 복사한 JSON을 붙여 넣으세요. 현재 페이지가 바뀌므로 빈 페이지에서 시작하는 것을 권장합니다.":
      [
    "Choose Import page data and paste JSON. This replaces the current page. Start with a blank page.",
    "ページ読込でJSONを貼り付けます。現在のページを置き換えるため空白ページで始めてください。",
    "导入页面时粘贴JSON。此操作会替换当前页，建议从空白页开始。",
    "Collez le JSON dans Importer la page. La page actuelle sera remplacée. Commencez sur une page vide."
  ],
  "도움말": ["Help", "ヘルプ", "帮助", "Aide"],
  "현재 화면에서 마지막 작업을 되돌립니다.": [
    "Undo the last action on this screen.",
    "直前の操作を取り消します。",
    "撤销上一步。",
    "Annule la dernière action."
  ],
  "되돌린 작업을 다시 적용합니다.": [
    "Redo the last undone action.",
    "取り消した操作をやり直します。",
    "恢复撤销的操作。",
    "Rétablit l’action annulée."
  ],
  "현재 악보를 이 기기에 저장합니다.": [
    "Save the current score on this device.",
    "端末に楽譜を保存します。",
    "将乐谱保存到本机。",
    "Enregistre la partition sur cet appareil."
  ],
  "새 악보 · 새 폴더": [
    "New score or folder",
    "新しい楽譜・フォルダー",
    "新乐谱或文件夹",
    "Nouvelle partition ou dossier"
  ],
  "내 문서에서 새 악보나 폴더를 만듭니다.": [
    "Create a score or folder in My scores.",
    "楽譜かフォルダーを作成します。",
    "新建乐谱或文件夹。",
    "Crée une partition ou un dossier."
  ],
  "편집 중에는 현재 페이지를, 악보 구성에서는 선택한 문구를 복제합니다.": [
    "Duplicate the current page or the selected layout item.",
    "現在のページか選択中の文字を複製します。",
    "复制当前页或选中的文本。",
    "Duplique la page ou le texte sélectionné."
  ],
  "내 문서에서 모눈 파일을 열어 새 사본을 만듭니다.": [
    "Open a MONUN file as a new copy in My scores.",
    "MONUNファイルをコピーとして開きます。",
    "以新副本打开MONUN文件。",
    "Ouvre une copie du fichier MONUN."
  ],
  "악보 편집에서 파일 형식과 쪽 범위를 선택합니다.": [
    "Choose the file format and pages in the editor.",
    "形式とページ範囲を選択します。",
    "选择格式和页面范围。",
    "Choisissez le format et les pages."
  ],
  "좌우 방향키로 페이지를 넘기고 Esc로 닫습니다.": [
    "Use left and right arrows to turn pages. Esc closes the preview.",
    "左右キーで移動、Escで終了します。",
    "左右键翻页，Esc关闭。",
    "Flèches pour tourner les pages, Échap pour fermer."
  ],
  "편집 도구 접기 · 펼치기": [
    "Toggle tools",
    "ツールの表示切替",
    "切换工具栏",
    "Afficher ou masquer les outils"
  ],
  "왼쪽 편집 도구 전체를 숨기거나 다시 엽니다.": [
    "Hide or show the editing tools on the left.",
    "左のツールを表示・非表示にします。",
    "显示或隐藏左侧工具。",
    "Affiche ou masque les outils à gauche."
  ],
  "이전 쪽 · 다음 쪽": [
    "Previous or next page",
    "前後のページ",
    "上一页或下一页",
    "Page précédente ou suivante"
  ],
  "악보와 인쇄 미리보기에서 페이지를 넘깁니다.": [
    "Turn pages in the score or print preview.",
    "楽譜とプレビューでページを移動します。",
    "在乐谱和预览中翻页。",
    "Change de page dans la partition ou l’aperçu."
  ],
  "확대 · 축소 · 100%": [
    "Zoom in, out or reset",
    "拡大・縮小・100%",
    "放大、缩小、100%",
    "Zoom avant, arrière ou 100 %"
  ],
  "굵게 · 기울임 · 밑줄": [
    "Bold, italic or underline",
    "太字・斜体・下線",
    "粗体、斜体、下划线",
    "Gras, italique ou souligné"
  ],
  "텍스트 입력창에서 문구 전체의 서식을 바꿉니다.": [
    "Format the entire text box.",
    "枠全体に書式を適用します。",
    "格式应用于整个文本框。",
    "Applique le style au cadre entier."
  ],
  "옥타브 올리기 · 내리기": [
    "Raise or lower octave",
    "オクターブ上下",
    "升降八度",
    "Monter ou descendre d’une octave"
  ],
  "선택한 음, 소박 또는 정간 전체에 적용합니다.": [
    "Applies to a note, subdivision or entire cell.",
    "音、区分、マス全体に適用します。",
    "应用于音符、分拍或整格。",
    "S’applique à la note, à la subdivision ou à la case."
  ],
  "이전 음 · 다음 음": [
    "Previous or next note",
    "前の音・次の音",
    "上一个或下一个音符",
    "Note précédente ou suivante"
  ],
  "한 정간 안의 세부 음까지 차례로 이동합니다.": [
    "Move through all notes including subdivisions.",
    "細分された音も順番に移動します。",
    "依次浏览所有细分音符。",
    "Parcourt toutes les notes, subdivisions comprises."
  ],
  "옆 각으로 이동": ["Adjacent column", "隣の列へ", "移至相邻列", "Colonne voisine"],
  "옆 각에서 같은 시점의 음을 선택합니다.": [
    "Select the note at the same time in the next column.",
    "隣の列の同じ時点の音を選びます。",
    "选择相邻列同一时刻的音符。",
    "Sélectionne la note au même instant dans la colonne voisine."
  ],
  "다음 소박 · 이전 소박": [
    "Next or previous subdivision",
    "次・前の区分",
    "下个或上个分拍",
    "Subdivision suivante ou précédente"
  ],
  "입력한 음을 확정하고 이동합니다.": [
    "Confirm the note and move.",
    "音を確定して移動します。",
    "确认音符并移动。",
    "Valide la note et déplace la sélection."
  ],
  "바로 입력 · 입력 취소": [
    "Quick input or cancel",
    "即時入力・取消",
    "快速输入或取消",
    "Saisie rapide ou annulation"
  ],
  "입력창으로 이동하거나 입력을 취소하고 악보로 돌아갑니다.": [
    "Focus the input field or cancel and return to the score.",
    "入力欄に移動するか入力を取り消して楽譜に戻ります。",
    "进入输入框或取消输入返回乐谱。",
    "Active la saisie ou revient à la partition."
  ],
  "율명 편집": ["Edit pitch", "音名編集", "编辑音名", "Modifier la note"],
  "선택한 음의 율명을 수정합니다. 정간을 길게 눌러도 됩니다.": [
    "Edit the pitch of a selected note. You can also hold a cell.",
    "音名を編集します。マスの長押しでも可能です。",
    "编辑音名，也可长按格子。",
    "Modifie la note. Un appui long fonctionne aussi."
  ],
  "소박 나누기 · 합치기": ["Split or merge", "分割・結合", "细分或合并", "Diviser ou fusionner"],
  "선택한 정간이나 소박을 2등분, 3등분하거나 다시 합칩니다.": [
    "Split a cell or subdivision into two or three equal parts or merge them.",
    "2・3等分または結合します。",
    "二等分、三等分或合并。",
    "Divise en deux ou trois parties égales ou les réunit."
  ],
  "지속표 · 쉼표": ["Sustain or rest", "延音・休符", "延音或休止", "Prolongation ou silence"],
  "기호를 입력하고 다음 칸으로 이동합니다.": [
    "Enter the mark and advance.",
    "記号を入れて次へ進みます。",
    "插入符号并前进。",
    "Insère le signe et avance."
  ],
  "음과 시김새 삭제": [
    "Delete note and ornaments",
    "音と装飾を削除",
    "删除音符和装饰音",
    "Effacer la note et ses ornements"
  ],
  "선택한 음과 그 음에 붙인 시김새를 지웁니다.": [
    "Remove the selected note and its ornaments.",
    "選択音とその装飾を消去します。",
    "删除所选音符及其装饰音。",
    "Efface la note et ses ornements."
  ],
  "비율 유지": ["Keep proportions", "縦横比を維持", "保持比例", "Garder les proportions"],
  "Shift + 모서리 드래그": [
    "Shift + drag corner",
    "Shift + 角をドラッグ",
    "Shift + 拖动角点",
    "Maj + glisser un coin"
  ],
  "악보 구성에서 정간 영역이나 문구의 원래 비율을 유지합니다.": [
    "Preserve the proportions of the grid or text while resizing.",
    "グリッドや文字の縦横比を維持します。",
    "保持网格或文本的宽高比。",
    "Conserve les proportions de la grille ou du texte."
  ],
  "자동 맞춤 잠시 해제": [
    "Temporarily disable snapping",
    "自動吸着を一時解除",
    "临时关闭吸附",
    "Suspendre le magnétisme"
  ],
  "정렬 기준을 무시하고 원하는 위치와 크기로 조절합니다.": [
    "Move or resize without snapping.",
    "吸着なしで移動・サイズ変更します。",
    "移动或缩放时不吸附。",
    "Déplace ou redimensionne sans magnétisme."
  ],
  "내 문서, 새 악보 설정, 악보 구성, 악보 편집에서 도움말을 엽니다.": [
    "Open Help from the library, new score screen, layout or editor.",
    "楽譜一覧、作成、配置、編集からヘルプを開きます。",
    "从乐谱库、新建、布局或编辑界面打开帮助。",
    "Ouvre l’aide depuis la bibliothèque, la création, la disposition ou l’éditeur."
  ],
  "단축키": ["Shortcuts", "ショートカット", "快捷键", "Raccourcis"],
  "오류 제보 및 의견 보내기": [
    "Report a bug or send feedback",
    "不具合報告とご意見",
    "报告错误或发送反馈",
    "Signaler un problème"
  ],
  "오류 제보": ["Report a bug", "不具合報告", "错误反馈", "Signaler un bug"],
  "기능이나 단축키 검색": [
    "Search tools and shortcuts",
    "機能やキーを検索",
    "搜索功能或快捷键",
    "Rechercher une commande"
  ],
  "검색 지우기": ["Clear search", "検索をクリア", "清除搜索", "Effacer la recherche"],
  "Mac에서는 ⌘와 Option을 사용합니다. 율명 입력 중에는 Esc로 악보에 돌아갑니다.": [
    "On Mac use ⌘ and Option. Press Esc to exit pitch input.",
    "Macでは⌘とOptionを使います。Escで音名入力を終了します。",
    "Mac使用⌘和Option，按Esc退出音名输入。",
    "Sur Mac, utilisez ⌘ et Option. Échap quitte la saisie des notes."
  ],
  "Windows에서는 Ctrl과 Alt를 사용합니다. 율명 입력 중에는 Esc로 악보에 돌아갑니다.": [
    "On Windows use Ctrl and Alt. Press Esc to exit pitch input.",
    "WindowsではCtrlとAltを使います。Escで音名入力を終了します。",
    "Windows使用Ctrl和Alt，按Esc退出音名输入。",
    "Sous Windows, utilisez Ctrl et Alt. Échap quitte la saisie des notes."
  ],
  "다른 기능 이름이나 단축키를 검색해 보세요.": [
    "Try another command name or shortcut.",
    "別の機能名やキーで検索してください。",
    "请尝试其他功能名或快捷键。",
    "Essayez une autre commande ou un autre raccourci."
  ],
  "화면": ["Display", "画面", "界面", "Écran"],
  "국립국악원 국악기 디지털 음원": [
    "National Gugak Center digital instruments",
    "国立国楽院デジタル音源",
    "国立国乐院数字音源",
    "Instruments du National Gugak Center"
  ],
  "테마를 기기에 저장하지 못했습니다.": [
    "Cannot save theme on this device.",
    "テーマを保存できません。",
    "无法保存主题。",
    "Impossible d’enregistrer le thème."
  ],
  "상령산 · 중령산": [
    "Sangnyeongsan · Jungnyeongsan",
    "Sangnyeongsan · Jungnyeongsan",
    "Sangnyeongsan · Jungnyeongsan",
    "Sangnyeongsan · Jungnyeongsan"
  ],
  "세령산 · 가락덜이": [
    "Seryeongsan · Garakdeori",
    "Seryeongsan · Garakdeori",
    "Seryeongsan · Garakdeori",
    "Seryeongsan · Garakdeori"
  ],
  "삼현도드리 · 염불도드리": [
    "Samhyeon dodeuri · Yeombul dodeuri",
    "Samhyeon dodeuri · Yeombul dodeuri",
    "Samhyeon dodeuri · Yeombul dodeuri",
    "Samhyeon dodeuri · Yeombul dodeuri"
  ],
  "타령 · 군악": [
    "Taryeong · Gunak",
    "Taryeong · Gunak",
    "Taryeong · Gunak",
    "Taryeong · Gunak"
  ],
  "가곡": ["Gagok", "Gagok", "Gagok", "Gagok"],
  "세조실록 6대강": [
    "Sejo Sillok · 6 groups",
    "世祖実録・6グループ",
    "世祖实录·6组",
    "Sejo Sillok · 6 groupes"
  ],
  "15분 이내의 구간을 선택하세요.": [
    "Select up to 15 minutes.",
    "15分以内にしてください。",
    "请选择不超过15分钟的片段。",
    "Sélectionnez 15 minutes au maximum."
  ],
  "산조가야금": [
    "Sanjo gayageum",
    "Sanjo gayageum",
    "Sanjo gayageum",
    "Sanjo gayageum"
  ],
  "양금": ["Yanggeum", "Yanggeum", "Yanggeum", "Yanggeum"],
  "순음": ["Pure tone", "純音", "纯音", "Son pur"],
  "태평소": ["Taepyeongso", "Taepyeongso", "Taepyeongso", "Taepyeongso"],
  "단소": ["Danso", "Danso", "Danso", "Danso"],
  "소금": ["Sogeum", "Sogeum", "Sogeum", "Sogeum"],
  "장구": ["Janggu", "Janggu", "Janggu", "Janggu"],
  "음이 6개를 넘습니다. 개별 소박에서 조절하세요.": [
    "Too many notes. Edit individual subdivisions for more than six notes.",
    "6音を超える場合は区分ごとに調整してください。",
    "超过六个音，请逐个分拍调整。",
    "Au-delà de six notes, modifiez chaque subdivision séparément."
  ],
  "기존 음과 시김새는 순서대로 배치합니다. 지속표는 선택한 모양대로 다시 넣습니다.": [
    "Notes and ornaments keep their order. Sustain marks follow the selected pattern.",
    "音と装飾の順序は維持し、延音記号は選んだパターンに合わせます。",
    "音符和装饰音保持原顺序，延音符按所选模式重新排列。",
    "L’ordre des notes et ornements est conservé. Les prolongations suivent le motif."
  ],
  "대강 구분 · 숫자 하나만 쓰면 대강선 없음": [
    "Beat groups · Enter one number for no dividers",
    "拍のグループ・数字1つで区切りなし",
    "节拍分组 · 单个数字表示不分组",
    "Groupes · Un seul nombre sans séparation"
  ],
  "아직 입력하지 않은 정간의 소박": [
    "Subdivisions for empty cells",
    "空のマスの分割数",
    "空格的分拍数",
    "Subdivisions des cases vides"
  ],
  "유지": ["Keep", "維持", "保留", "Conserver"],
  "지면 기본값": ["Page default", "ページ既定値", "页面默认值", "Par défaut"],
  "재생할 범위를 선택하세요.": [
    "Choose a playback range.",
    "再生範囲を選択します。",
    "选择播放范围。",
    "Choisissez une plage de lecture."
  ],
  "정지했습니다.": ["Stopped", "停止しました。", "已停止。", "Lecture arrêtée."],
  "황종을 80~880 Hz 사이로 입력해 주세요.": [
    "Enter a frequency from 80 to 880 Hz.",
    "80～880 Hzで指定してください。",
    "请输入80至880 Hz。",
    "Choisissez entre 80 et 880 Hz."
  ],
  "악보를 소리로 바꾸고 있습니다…": [
    "Preparing audio…",
    "音声準備中…",
    "正在准备音频…",
    "Préparation du son…"
  ],
  "이 범위에 재생할 율명이나 장구 기호가 없습니다.": [
    "No notes or drum strokes in this range.",
    "この範囲に音や打奏記号がありません。",
    "此范围内没有音符或鼓点。",
    "Aucune note ni frappe dans cette plage."
  ],
  "저장했습니다.": ["Saved", "保存しました。", "已保存。", "Enregistré."],
  "국립국악원 단음": [
    "National Gugak Center samples",
    "国立国楽院の音源",
    "国立国乐院采样",
    "Sons du National Gugak Center"
  ],
  "합성음": ["Synthesized", "合成音", "合成音", "Son synthétique"],
  "소리": ["Sound", "音声", "声音", "Son"],
  "아직 확정하지 않은 율명은 재생에서 제외됩니다.": [
    "Unconfirmed pitches are not played.",
    "未確定の音は再生されません。",
    "未确认的音符不会播放。",
    "Les notes non validées sont ignorées."
  ],
  "여기부터": ["From here", "ここから", "从此处", "À partir d’ici"],
  "현재 각": ["Current column", "現在の列", "当前列", "Colonne actuelle"],
  "총보 듣기": ["Play ensemble", "総譜再生", "播放总谱", "Lecture d’ensemble"],
  "함께 듣기": ["Play together", "合奏", "合奏", "Ensemble"],
  "듣기 악기": ["Instrument", "再生楽器", "播放乐器", "Instrument"],
  "장구 함께 듣기": ["Include Janggu", "チャングを含める", "加入长鼓", "Avec janggu"],
  "황종 기준음  ·  12평균율": [
    "Hwangjong reference · Equal temperament",
    "黄鐘の基準音 · 十二平均律",
    "黄钟基准音 · 十二平均律",
    "Hwangjong · Tempérament égal"
  ],
  "향악 E♭4": ["Hyangak E♭4", "郷楽 E♭4", "乡乐 E♭4", "Hyangak E♭4"],
  "아악·당악 C4": ["Aak and Dangak C4", "雅楽・唐楽 C4", "雅乐与唐乐 C4", "Aak et Dangak C4"],
  "황종 직접 조율": [
    "Tune Hwangjong manually",
    "黄鐘の手動調律",
    "手动调节黄钟",
    "Accorder Hwangjong"
  ],
  "− 반음": ["− Semitone", "− 半音", "− 半音", "− Demi-ton"],
  "+ 반음": ["+ Semitone", "+ 半音", "+ 半音", "+ Demi-ton"],
  "황종 듣기": ["Listen to Hwangjong", "黄鐘を聴く", "试听黄钟", "Écouter Hwangjong"],
  "음원 출처": ["Sound credits", "音源情報", "音源信息", "Crédits audio"],
  "국립국악원 〈국악기 디지털 음원〉 단음 편집 · 공공누리 제1유형\n이 음색을 그대로 저장하려면 WAV를 선택하세요.": [
    "National Gugak Center samples · KOGL Type 1. Choose WAV to preserve this sound.",
    "国立国楽院の音源 · KOGL第1類。音色を保つにはWAVを選択してください。",
    "国立国乐院采样 · KOGL第1类。选择WAV可保留音色。",
    "Sons du National Gugak Center · KOGL type 1. Choisissez WAV pour conserver le timbre."
  ],
  "MIDI 저장": ["Save MIDI", "MIDI保存", "保存MIDI", "Enregistrer en MIDI"],
  "WAV 저장": ["Save WAV", "WAV保存", "保存WAV", "Enregistrer en WAV"],
  "설정 적용": ["Apply settings", "設定を適用", "应用设置", "Appliquer"],
  "정지": ["Stop", "停止", "停止", "Arrêter"],
  "재생": ["Play", "再生", "播放", "Lecture"],
  "미리보기 닫기": ["Close preview", "プレビューを閉じる", "关闭预览", "Fermer l’aperçu"],
  "쪽 맞춤": ["Fit page", "ページに合わせる", "适合页面", "Ajuster à la page"],
  "확정하지 않은 율명은 미리보기에 반영되지 않습니다.": [
    "Unconfirmed pitches are hidden in preview.",
    "未確定の音は表示されません。",
    "预览不显示未确认的音符。",
    "Les notes non validées sont masquées."
  ],
  "미리보기 이전 쪽": ["Previous preview page", "前のページ", "上一页", "Page précédente"],
  "미리보기 다음 쪽": ["Next preview page", "次のページ", "下一页", "Page suivante"],
  "페이지 번호 숨김": [
    "Page numbers hidden",
    "ページ番号非表示",
    "已隐藏页码",
    "Pagination masquée"
  ],
  "첨부할 화면에 개인정보가 없는지 확인하세요.": [
    "Check the screenshot for private information.",
    "添付画像に個人情報がないか確認してください。",
    "请检查截图是否包含个人信息。",
    "Vérifiez que la capture ne contient pas de données personnelles."
  ],
  "메일 주소와 본문을 복사했습니다.": [
    "Copied recipient and message.",
    "宛先と本文をコピーしました。",
    "已复制收件人和正文。",
    "Destinataire et message copiés."
  ],
  "메일 초안을 저장했습니다. 메일 앱에서 열어 받는 사람을 확인한 뒤 보내세요.": [
    "Draft saved. Open it in your mail app, check the recipient and send.",
    "下書きを保存しました。メールアプリで宛先を確認して送信してください。",
    "草稿已保存。请在邮件应用中核对收件人后发送。",
    "Brouillon enregistré. Vérifiez le destinataire dans votre messagerie avant l’envoi."
  ],
  "내용이 길어 메일 초안 저장 또는 복사를 이용해 주세요.": [
    "Message too long. Save a draft or copy the message.",
    "本文が長すぎます。下書き保存かコピーを選択してください。",
    "内容太长，请保存草稿或复制。",
    "Message trop long. Copiez-le ou enregistrez un brouillon."
  ],
  "메일 앱에서 내용을 확인한 뒤 보내기를 눌러 주세요.": [
    "Review and send in your mail app.",
    "メールアプリで確認して送信してください。",
    "请在邮件应用中确认并发送。",
    "Vérifiez et envoyez depuis votre messagerie."
  ],
  "기본 메일 앱이 없습니다. 복사하거나 초안을 저장하세요.": [
    "No default mail app. Copy the message or save a draft.",
    "既定のメールアプリがありません。コピーまたは下書き保存してください。",
    "没有默认邮件应用，请复制或保存草稿。",
    "Aucune messagerie par défaut. Copiez ou enregistrez un brouillon."
  ],
  "8MB 이하의 PNG 또는 JPG를 선택하세요.": [
    "Choose a PNG or JPG up to 8 MB.",
    "8 MB以下のPNGまたはJPGを選択してください。",
    "请选择不超过8 MB的PNG或JPG。",
    "Choisissez un PNG ou JPG de 8 Mo maximum."
  ],
  "메일 앱을 열거나 저장하지 못했습니다. 본문 복사를 이용해 주세요.": [
    "Cannot open email or save the draft. Copy the message instead.",
    "メールを開くか保存できません。本文をコピーしてください。",
    "无法打开或保存邮件，请复制正文。",
    "Impossible d’ouvrir ou d’enregistrer le message. Copiez le texte."
  ],
  "기능 제안": ["Feature request", "機能提案", "功能建议", "Suggestion"],
  "사용 불편": ["Usability issue", "使いにくい点", "使用不便", "Ergonomie"],
  "어떤 작업 중에 무슨 일이 있었나요?\n원하시는 동작도 함께 적어 주세요.": [
    "What were you doing? Describe what happened and what you expected.",
    "操作内容、発生した問題、期待する動作をお書きください。",
    "请描述操作步骤、出现的问题和预期结果。",
    "Décrivez vos actions, le problème et le résultat attendu."
  ],
  "모눈 버전과 운영체제 정보 포함": [
    "Include MONUN version and operating system",
    "バージョンとOSを含める",
    "包含版本和操作系统",
    "Inclure la version et le système"
  ],
  "화면 이미지 첨부 · 8MB 이하": [
    "Attach screenshot up to 8 MB",
    "画像添付 · 8 MB以下",
    "添加截图 · 最大8 MB",
    "Joindre une capture · 8 Mo max."
  ],
  "이미지 미리보기 불가": [
    "Image preview unavailable",
    "画像を表示できません",
    "无法预览图片",
    "Aperçu indisponible"
  ],
  "첨부 삭제": ["Remove attachment", "添付削除", "移除附件", "Retirer la pièce jointe"],
  "악보는 자동으로 첨부되지 않습니다. 메일 앱에서 직접 보내야 접수됩니다.": [
    "Scores are not attached automatically. Send from your mail app to submit.",
    "楽譜は自動添付されません。メールアプリで送信してください。",
    "不会自动附加乐谱。请在邮件应用中发送。",
    "Aucune partition jointe automatiquement. Envoyez depuis votre messagerie."
  ],
  "첨부파일을 포함하려면 메일 초안(.eml)을 저장하고 지원되는 메일 앱에서 열어 보내세요. 복사 시 본문만 포함됩니다.": [
    "Save an EML draft and open it in a supported mail app to send attachments. Copy includes text only.",
    "添付するには下書き(.eml)を保存し対応メールアプリで送信します。コピーは本文のみです。",
    "如需附件，请保存.eml草稿并在兼容的邮件应用中发送。复制仅含正文。",
    "Pour joindre un fichier, enregistrez le brouillon .eml puis envoyez-le depuis une messagerie compatible. La copie contient uniquement le texte."
  ],
  "내용 확인": ["Review message", "内容確認", "检查内容", "Vérifier"],
  "수정": ["Edit", "編集", "编辑", "Modifier"],
  "복사": ["Copy", "コピー", "复制", "Copier"],
  "초안 저장": ["Save draft", "下書き保存", "保存草稿", "Brouillon"],
  "메일 앱 열기": ["Open mail app", "メールを開く", "打开邮件", "Ouvrir la messagerie"],
  "장단 기호를 불러오지 못했습니다.": [
    "Cannot load rhythm marks.",
    "リズム記号を読み込めません。",
    "无法加载节奏符号。",
    "Chargement des signes rythmiques impossible."
  ],
  "기호를 선택하면 다음 박으로 이동합니다.": [
    "Selecting a symbol advances to the next beat.",
    "記号を選ぶと次の拍に進みます。",
    "选择符号后前进到下一拍。",
    "Après chaque signe, passez au temps suivant."
  ],
  "지우기": ["Clear", "消去", "清除", "Effacer"],
  "악곡명 구분선 · 좌우로 끌어 너비 조절": [
    "Title divider · Drag horizontally to resize",
    "曲名の区切り線・左右にドラッグ",
    "曲名分隔线 · 左右拖动",
    "Séparateur du titre · Glisser horizontalement"
  ],
  "세로 구분선 · 좌우로 이동": [
    "Vertical divider · Drag horizontally",
    "縦線・左右にドラッグ",
    "竖分隔线 · 左右拖动",
    "Ligne verticale · Glisser horizontalement"
  ],
  "기기 기본": ["System font", "システムフォント", "系统字体", "Police système"],
  "떠이정간체": ["TteoiJeonggan", "TteoiJeonggan", "TteoiJeonggan", "TteoiJeonggan"],
  "애플 SD 산돌고딕 Neo": [
    "Apple SD Gothic Neo",
    "Apple SD Gothic Neo",
    "Apple SD Gothic Neo",
    "Apple SD Gothic Neo"
  ],
  "애플 명조": ["AppleMyungjo", "AppleMyungjo", "AppleMyungjo", "AppleMyungjo"],
  "나눔고딕": ["Nanum Gothic", "Nanum Gothic", "Nanum Gothic", "Nanum Gothic"],
  "나눔명조": [
    "Nanum Myeongjo",
    "Nanum Myeongjo",
    "Nanum Myeongjo",
    "Nanum Myeongjo"
  ],
  "맑은 고딕": ["Malgun Gothic", "Malgun Gothic", "Malgun Gothic", "Malgun Gothic"],
  "본고딕": ["Noto Sans CJK", "Noto Sans CJK", "Noto Sans CJK", "Noto Sans CJK"],
  "본명조": [
    "Noto Serif CJK",
    "Noto Serif CJK",
    "Noto Serif CJK",
    "Noto Serif CJK"
  ],
  "밝기": ["Brightness","明度","亮度","Luminosité"],
  "불투명도": ["Opacity","不透明度","不透明度","Opacité"],
  "글자 굵기": ["Stroke weight","文字の太さ","笔画粗细","Épaisseur des traits"],
  "사용자 글꼴 추가": ["Add custom font","カスタムフォントを追加","添加自定义字体","Ajouter une police"],
  "글꼴 이름": ["Font name","フォント名","字体名称","Nom de la police"],
  "사용이 허용된 TTF 또는 OTF 파일을 선택하세요.": ["Choose a TTF or OTF file you have permission to use.","利用許諾のある TTF または OTF を選択してください。","选择获准使用的 TTF 或 OTF 文件。","Choisissez un fichier TTF ou OTF que vous êtes autorisé à utiliser."],
  "글꼴을 추가하지 못했습니다. 파일 형식과 중복 이름을 확인하세요.": ["Could not add the font. Check the file format and duplicate names.","フォントを追加できません。形式と名前の重複を確認してください。","无法添加字体。请检查格式及名称是否重复。","Impossible d’ajouter la police. Vérifiez le format et les doublons."],
  "혜안 궁서체 (설치 필요)": ["Hyean Gungseo (install required)","Hyean 宮書体（要インストール）","慧安宫书体（需安装）","Hyean Gungseo (installation requise)"],
  "파일 선택": ["Choose file","ファイルを選択","选择文件","Choisir un fichier"],
  "기본 색상 셀 또는 색상 디스크로 선택하고 HEX 코드도 입력할 수 있습니다. 사용자 글꼴 추가로 TTF·OTF를 가져오세요. 글자 굵기와 자간을 독립적으로 조절할 수 있습니다.": ["Choose a preset or color wheel, or enter a HEX code. Import TTF/OTF using Add custom font. Adjust stroke weight and spacing separately.","既定色、色相ディスク、HEX コードから選択できます。カスタムフォントで TTF・OTF を読み込み、文字の太さと字間を個別に調整できます。","可选预设色、色盘或输入 HEX 代码。导入 TTF/OTF 自定义字体，分别调整笔画粗细和字距。","Choisissez une couleur prédéfinie, le disque ou un code HEX. Importez TTF/OTF, puis réglez séparément l’épaisseur et l’espacement."],
  "굵게, 기울임, 밑줄, 취소선을 조합하세요. 하이라이트 불투명도는 슬라이더 또는 0~100% 숫자로 조절합니다. 금지 표시를 누르면 배경색이 사라집니다.": ["Combine bold, italic, underline and strikethrough. Adjust highlight opacity with the slider or a 0–100% value. Clear highlight removes the background.","太字、斜体、下線、取り消し線を組み合わせます。ハイライトの不透明度はスライダーまたは 0〜100% で指定できます。解除で背景色が消えます。","组合粗体、斜体、下划线及删除线。通过滑块或输入 0–100% 调节高亮不透明度，清除按钮可移除背景色。","Combinez gras, italique, souligné et barré. Réglez l’opacité du surlignage avec le curseur ou 0 à 100 %. Effacez le fond avec le bouton d’annulation."],
  "숨표": ["Breath mark","息継ぎ記号","换气记号","Signe de respiration"],
  "소박을 선택하고 음정의 숨표 버튼을 누르면 선택한 소박의 끝 경계에 표시됩니다. 같은 위치를 다시 누르면 지워지며, 각의 마지막 경계에는 추가하지 않습니다.": ["Select a subbeat and press the breath mark button to place it at the end boundary. Press again to remove it. No mark is placed at the end of the column.","小拍を選択して息継ぎボタンを押すと末尾の境界に表示されます。再度押すと消え、列の末尾には追加されません。","选择小拍后点击换气按钮，在该小拍结束边界标记。再次点击移除，列尾不添加。","Sélectionnez une subdivision et appuyez sur le signe de respiration pour le placer à sa fin. Appuyez à nouveau pour l’effacer. Pas de signe en fin de colonne."],
  "색상 직접 입력": ["Custom color", "色を指定", "自定义颜色", "Couleur personnalisée"],
  "16진수 색상 코드 6자리를 입력하세요.": [
    "Enter a six-digit hexadecimal color.",
    "16進数6桁を入力してください。",
    "请输入六位十六进制颜色代码。",
    "Saisissez six chiffres hexadécimaux."
  ],
  "색상 코드를 확인하세요.": [
    "Check the color code.",
    "色コードを確認してください。",
    "请检查颜色代码。",
    "Vérifiez le code couleur."
  ],
  "선택": ["Select", "選択", "选择", "Choisir"],
  "하이라이트": ["Highlight", "ハイライト", "高亮", "Surlignage"],
  "글자 색상": ["Text color", "文字色", "文字颜色", "Couleur du texte"],
  "하이라이트 지우기": ["Clear highlight", "ハイライト解除", "清除高亮", "Effacer le surlignage"],
  "색상 코드 입력": ["Enter color code", "色コード入力", "输入颜色代码", "Code couleur"],
  "곡명, 가사, 장 표시 등을 입력하세요": [
    "Enter a title, lyrics or section name",
    "曲名、歌詞、楽章名など",
    "输入曲名、歌词或乐章名",
    "Titre, paroles ou section"
  ],
  "내용을 입력해 주세요.": [
    "Enter text.",
    "文字を入力してください。",
    "请输入文本。",
    "Saisissez du texte."
  ],
  "복제 및 순서": ["Copy and order", "複製と順序", "复制与排序", "Copie et ordre"],
  "기기에 없는 글꼴은 대체 글꼴로 표시됩니다.": [
    "Missing fonts are replaced automatically.",
    "未導入のフォントは代替表示されます。",
    "缺失字体将自动替换。",
    "Les polices absentes sont remplacées."
  ],
  "가운데": ["Center", "中央", "居中", "Centre"],
  "회전": ["Rotate", "回転", "旋转", "Rotation"],
  "비틀기": ["Skew", "傾き", "倾斜", "Inclinaison"],
  "자간": ["Letter spacing", "字間", "字距", "Espacement"],
  "줄 간격": ["Line spacing", "行間", "行距", "Interligne"],
  "각도와 간격 초기화": [
    "Reset angles and spacing",
    "角度と間隔をリセット",
    "重置角度和间距",
    "Réinitialiser angles et espacements"
  ],
  "가로 위치": ["Horizontal position", "横位置", "水平位置", "Position X"],
  "세로 위치": ["Vertical position", "縦位置", "垂直位置", "Position Y"],
  "악곡명 편집": ["Edit movement title", "曲名を編集", "编辑曲名", "Modifier le titre"],
  "언어 설정을 저장하지 못했습니다.": [
    "Could not save language.",
    "言語を保存できませんでした。",
    "无法保存语言设置。",
    "Impossible d’enregistrer la langue."
  ],
  "정악대금": [
    "Jeongak daegeum",
    "Jeongak daegeum",
    "Jeongak daegeum",
    "Jeongak daegeum"
  ],
  "정악가야금": [
    "Jeongak gayageum",
    "Jeongak gayageum",
    "Jeongak gayageum",
    "Jeongak gayageum"
  ],
  "산조대금": ["Sanjo daegeum", "Sanjo daegeum", "Sanjo daegeum", "Sanjo daegeum"],
  "배탁성": ["Very low", "倍濁声", "倍浊声", "Très grave"],
  "탁성": ["Low", "濁声", "浊声", "Grave"],
  "중성": ["Middle", "中声", "中声", "Médium"],
  "청성": ["High", "清声", "清声", "Aigu"],
  "중청성": ["Very high", "重清声", "重清声", "Très aigu"],
  "시가": ["Duration", "音価", "时值", "Durée"],
  "셈여림": ["Dynamics", "強弱", "力度", "Nuances"],
  "현악 주법": ["Strings", "弦楽奏法", "弦乐技法", "Cordes"],
  "음역": ["Register", "音域", "音域", "Registre"],
  "타악기·신호": [
    "Percussion and cues",
    "打楽器と合図",
    "打击乐与提示",
    "Percussions et signaux"
  ],
  "활 주법": ["Bowing", "運弓", "弓法", "Coups d’archet"],
  "성악·표현": ["Voice", "声楽", "声乐", "Chant"],
  "해금·아쟁 주법": ["Haegeum and ajaeng", "ヘグム・アジェン", "奚琴与牙筝", "Haegeum et ajaeng"],
  "기타 시김새": ["Other ornaments", "その他の装飾音", "其他装饰音", "Autres ornements"],
  "뒷시김새·율명축약": [
    "Trailing ornaments and abbreviations",
    "後飾音・略記",
    "后装饰音与缩写",
    "Ornements finaux et abréviations"
  ],
  "거문고·현악 주법": [
    "Geomungo and strings",
    "コムンゴ・弦楽",
    "玄琴与弦乐",
    "Geomungo et cordes"
  ],
  "늘리기": ["Increase", "増やす", "增加", "Augmenter"],
  "최근 오류": ["Recent errors", "最近のエラー", "最近的错误", "Erreurs récentes"],
  "미인식": ["Unrecognized", "認識不可", "未识别", "Non reconnus"],
  "언어": ["Language", "言語", "语言", "Langue"],
  "행간을 위아래로 드래그하세요": [
    "Drag vertically in the gap",
    "列間を上下にドラッグ",
    "在列间上下拖动",
    "Glissez verticalement entre les colonnes"
  ],
  "표시한 행간을 누르세요": [
    "Click the highlighted gap",
    "表示された列間をクリック",
    "点击标出的列间位置",
    "Cliquez dans l’espace indiqué"
  ]
};
final language = ValueNotifier<int>(0);
// Templates keep user content and numbers out of the translation dictionary.
final _hangul = RegExp('[가-힣]');
final _patterns = <(RegExp, List<String>)>[
  (
    RegExp(
        "^안쪽을 끌어 이동하고, 가장자리로 가로나 세로만 조절하세요\\. Shift를 누른 채 모서리를 끌면 비율을 유지합니다\\. ([\\s\\S]*?) 키를 누르면 자동 맞춤이 잠시 꺼집니다\\.\$"),
    [
      "Drag inside to move or drag an edge to resize one dimension. Hold Shift at a corner to keep proportions. Hold @ to disable snapping.",
      "内側をドラッグして移動、辺でサイズ調整。Shiftで縦横比を維持、@で吸着を一時解除します。",
      "拖动内部移动，拖动边缘调整单一尺寸。按Shift拖动角点保持比例，按@暂停吸附。",
      "Glissez au centre pour déplacer, sur un bord pour redimensionner. Maj conserve les proportions. @ suspend le magnétisme."
    ]
  ),
  (
    RegExp(
        "^텍스트를 끌면 정간선, 행간의 중심, 다른 문구의 가장자리와 중심에 맞춰집니다\\. ([\\s\\S]*?) 키를 누른 채 끌면 자유롭게 옮길 수 있습니다\\.\$"),
    [
      "Drag text to snap to grid lines, gap centers or other text edges and centers. Hold @ to move freely.",
      "グリッド線、列間の中央、他の文字の端や中央に吸着します。@で自由に移動できます。",
      "可吸附至网格线、列间中心或其他文本的边缘及中心。按住@可自由移动。",
      "Le texte s’aligne sur la grille, le milieu des espaces et les bords ou centres des textes. Maintenez @ pour le déplacer librement."
    ]
  ),
  (
    RegExp(
        "^입력된 소박 ([\\s\\S]*?)개의 내용이 사라집니다\\. 남는 소박의 내용은 유지되며, 실행 취소로 되돌릴 수 있습니다\\. 계속하시겠습니까\\?\$"),
    [
      "Contents of @ subdivisions will be lost. Remaining subdivisions are preserved. You can undo this. Continue?",
      "@区分の内容が削除されます。残りは維持され、元に戻せます。続けますか？",
      "将清除@个分拍的内容。其余保留，可撤销。继续吗？",
      "Effacer le contenu de @ subdivisions ? Les autres sont conservées. Cette action est réversible."
    ]
  ),
  (
    RegExp(
        "^입력한 정간과 기호 중 ([\\s\\S]*?)개가 지면을 벗어나 삭제됩니다\\. 실행 취소할 수 있습니다\\. 계속하시겠습니까\\?\$"),
    [
      "@ cells or symbols will fall outside the page and be deleted. You can undo this. Continue?",
      "@個のマスまたは記号が範囲外となり削除されます。元に戻せます。続けますか？",
      "@个格子或符号超出页面，将被删除。可撤销。继续吗？",
      "@ cases ou signes hors page seront supprimés. Action réversible. Continuer ?"
    ]
  ),
  (
    RegExp(
        "^새 배치의 범위 밖에 있는 음·기호·각별 장단 설정 ([\\s\\S]*?)개가 삭제됩니다\\. 계속하시겠습니까\\?\$"),
    [
      "The new layout will remove @ notes, marks or rhythm settings. Continue?",
      "音符・記号・リズム設定が@件削除されます。続けますか？",
      "将删除@个音符、符号或节奏设置。继续吗？",
      "La mise en page supprimera @ notes, symboles ou réglages rythmiques. Continuer ?"
    ]
  ),
  (
    RegExp(
        "^악보 위에서 ([\\s\\S]*?) 키와 마우스 휠을 함께 써도 됩니다\\. ([\\s\\S]*?) 키로도 확대할 수 있습니다\\.\$"),
    [
      "Hold @ and scroll over the score. Use @ to zoom in.",
      "@を押しながらホイールで拡大縮小します。@でも拡大できます。",
      "按住@并滚动可缩放，也可按@放大。",
      "Maintenez @ et utilisez la molette. Utilisez @ pour agrandir."
    ]
  ),
  (
    RegExp("^이 위치에서 자동 분할할 수 없습니다\\. 최대 ([\\s\\S]*?)음, 깊이 4단계입니다\\.\$"),
    [
      "Cannot split here. Maximum @ notes and four levels.",
      "分割できません。最大@音、4階層です。",
      "无法细分。最多@个音，4层。",
      "Division impossible. Limite de @ notes et 4 niveaux."
    ]
  ),
  (
    RegExp(
        "^각 소박을 다시 2·3등분할 수 있습니다\\. 예: ([\\s\\S]*?) × 3 → 1/([\\s\\S]*?)박\\.\$"),
    [
      "Split each subdivision into two or three. Example: @ × 3 → 1/@ beat.",
      "さらに2・3等分できます。例：@ × 3 → 1/@拍。",
      "可继续二或三等分。例如 @ × 3 → 1/@拍。",
      "Divisez encore par 2 ou 3. Exemple : @ × 3 → 1/@ temps."
    ]
  ),
  (
    RegExp("^보관함을 열 수 없습니다\\. 기존 저장 파일은 변경하지 않았습니다\\.\n([\\s\\S]*?)\$"),
    [
      "Cannot open the library. Existing files are unchanged. @",
      "楽譜を開けません。既存ファイルは変更されていません。@",
      "无法打开乐谱库，原文件未更改。@",
      "Bibliothèque inaccessible. Fichiers inchangés. @"
    ]
  ),
  (
    RegExp("^([\\s\\S]*?)페이지 전체를 삭제하시겠습니까\\? 실행 취소로 복원할 수 있습니다\\.\$"),
    [
      "Delete page @? You can undo this.",
      "@ページを削除しますか？元に戻せます。",
      "删除第@页吗？可以撤销。",
      "Supprimer la page @ ? Cette action est réversible."
    ]
  ),
  (
    RegExp("^모든 쪽에서 ([\\s\\S]*?)파트 뒤의 음과 시김새가 삭제됩니다\\. 계속할까요\\?\$"),
    [
      "Notes and ornaments after part @ will be removed on every page. Continue?",
      "全ページで第@パートより後の音と装飾を削除しますか？",
      "将删除所有页面中第@声部之后的音符和装饰音。继续吗？",
      "Supprimer les notes et ornements après la partie @ sur toutes les pages ?"
    ]
  ),
  (
    RegExp("^저장에 실패했습니다\\. 파일 권한과 용량을 확인하세요\\. \\(([\\s\\S]*?)\\)\$"),
    [
      "Save failed. Check permissions and free space. (@)",
      "保存失敗。権限と空き容量を確認してください。(@)",
      "保存失败。检查权限和剩余空间。(@)",
      "Échec. Vérifiez les autorisations et l’espace disponible. (@)"
    ]
  ),
  (
    RegExp("^([\\s\\S]*?)박부터 입력된 장단 기호가 삭제됩니다\\. 계속하시겠습니까\\?\$"),
    [
      "Rhythm marks from beat @ onwards will be deleted. Continue?",
      "@拍目以降のリズム記号が削除されます。続けますか？",
      "将删除第@拍及之后的节奏符号。继续吗？",
      "Supprimer les signes rythmiques à partir du temps @ ?"
    ]
  ),
  (
    RegExp("^기기에 저장하지 못했습니다\\. 다시 저장해 주세요\\. \\(([\\s\\S]*?)\\)\$"),
    [
      "Could not save on this device. Try again. (@)",
      "保存できません。再試行してください。(@)",
      "本机保存失败，请重试。(@)",
      "Échec de l’enregistrement local. Réessayez. (@)"
    ]
  ),
  (
    RegExp("^([\\s\\S]*?) 모서리 · 자유 조절  /  Shift로 비율 유지\$"),
    [
      "@ corner · Resize freely or hold Shift to keep proportions",
      "@・自由に調整、Shiftで縦横比を維持",
      "@角 · 自由调整，按Shift保持比例",
      "Coin @ · Maj pour garder les proportions"
    ]
  ),
  (
    RegExp("^이 각에만 적용합니다\\. 현재 지면은 최대 ([\\s\\S]*?)정간입니다\\.\$"),
    [
      "Only this column changes. Maximum @ cells.",
      "この列のみ。最大@マス。",
      "仅此列，最多@格。",
      "Uniquement cette colonne, maximum @ cases."
    ]
  ),
  (
    RegExp("^소박을 ([\\s\\S]*?)등분했습니다\\. 선택 음의 시가는 ([\\s\\S]*?)박입니다\\.\$"),
    [
      "Split into @ equal parts. Selected duration: @ beats.",
      "@等分しました。選択音は@拍です。",
      "已分为@等份，所选音为@拍。",
      "@ subdivisions égales. Durée : @ temps."
    ]
  ),
  (
    RegExp("^“([\\s\\S]*?)” 악보의 모든 페이지를 삭제하시겠습니까\\?\$"),
    [
      "Delete all pages of “@”?",
      "「@」の全ページを削除しますか？",
      "删除“@”的所有页面吗？",
      "Supprimer toutes les pages de « @ » ?"
    ]
  ),
  (
    RegExp(
        "^([\\s\\S]*?)   ([\\s\\S]*?) × ([\\s\\S]*?) mm   ·   여백 ([\\s\\S]*?) mm\$"),
    [
      "@   @ × @ mm · Margin @ mm",
      "@   @ × @ mm · 余白 @ mm",
      "@   @ × @ mm · 边距 @ mm",
      "@   @ × @ mm · Marge @ mm"
    ]
  ),
  (
    RegExp("^0\\.11   ·   ([\\s\\S]*?)박    ([\\s\\S]*?)각 × ([\\s\\S]*?)줄\$"),
    [
      "0.11 · @ beats · @ columns × @ lines",
      "0.11 · @拍 · @列 × @行",
      "0.11 · @拍 · @列 × @行",
      "0.11 · @ temps · @ col. × @ lignes"
    ]
  ),
  (
    RegExp("^선택한 ([\\s\\S]*?)박에 율명·문자를 입력했습니다\\.\$"),
    [
      "Pitch or text entered at @ beats.",
      "@拍に音・文字を入力しました。",
      "已在@拍处输入音符或文本。",
      "Note ou texte saisi sur @ temps."
    ]
  ),
  (
    RegExp("^이 기기  ·  폴더 ([\\s\\S]*?)개   악보 ([\\s\\S]*?)개\$"),
    [
      "This device · @ folders · @ scores",
      "この端末 · フォルダー@件 楽譜@件",
      "本机 · @个文件夹 @份乐谱",
      "Cet appareil · @ dossiers · @ partitions"
    ]
  ),
  (
    RegExp("^([\\s\\S]*?)박 이후의 장구 기호가 삭제됩니다\\.\$"),
    [
      "Drum marks after beat @ will be removed.",
      "@拍目より後の打奏記号が削除されます。",
      "将删除第@拍之后的鼓点。",
      "Les frappes après le temps @ seront supprimées."
    ]
  ),
  (
    RegExp("^([\\s\\S]*?) · ([\\s\\S]*?)번째 정간 옆에 배치했습니다\\.\$"),
    [
      "@ placed beside cell @.",
      "@を@マス目の横に配置しました。",
      "@已放在第@格旁。",
      "@ à côté de la case @."
    ]
  ),
  (
    RegExp("^합계를 1~([\\s\\S]*?) 사이로 입력해 주세요\\.\$"),
    [
      "Enter a total from 1 to @.",
      "合計を1～@にしてください。",
      "总数应在1到@之间。",
      "Total entre 1 et @."
    ]
  ),
  (
    RegExp("^이번 실행의 오류 기록 포함 \\(([\\s\\S]*?)건\\)\$"),
    [
      "Include errors from this session (@)",
      "今回のエラーを含める（@件）",
      "包含本次错误记录（@条）",
      "Inclure les erreurs de cette session (@)"
    ]
  ),
  (
    RegExp("^([\\s\\S]*?)각 × ([\\s\\S]*?)줄   ·   한 쪽 ([\\s\\S]*?)장단\$"),
    [
      "@ columns × @ lines · @ cycles per page",
      "@列 × @行 · 1ページ@周期",
      "@列 × @行 · 每页@个周期",
      "@ col. × @ lignes · @ cycles par page"
    ]
  ),
  (
    RegExp("^빈 폴더 “([\\s\\S]*?)”을 삭제하시겠습니까\\?\$"),
    [
      "Delete empty folder “@”?",
      "空のフォルダー「@」を削除しますか？",
      "删除空文件夹“@”吗？",
      "Supprimer le dossier vide « @ » ?"
    ]
  ),
  (
    RegExp("^1~([\\s\\S]*?)쪽 안에서 범위를 입력하세요\\.\$"),
    [
      "Enter a range from 1 to @.",
      "1～@ページ内で指定してください。",
      "请输入1到@之间的页码。",
      "Choisissez des pages entre 1 et @."
    ]
  ),
  (
    RegExp("^([\\s\\S]*?) · 클릭하여 편집, 끌어서 이동\$"),
    [
      "@ · Click to edit or drag to move",
      "@ · クリックで編集、ドラッグで移動",
      "@ · 点击编辑，拖动移动",
      "@ · Cliquer pour modifier, glisser pour déplacer"
    ]
  ),
  (
    RegExp("^율명 옆에 ([\\s\\S]*?) 기호를 넣었습니다\\.\$"),
    [
      "Added @ beside the pitch.",
      "音名の横に@を追加しました。",
      "已在音名旁添加@。",
      "@ ajouté près de la note."
    ]
  ),
  (
    RegExp("^합계를 ([\\s\\S]*?)정간으로 맞춰 주세요\\.\$"),
    [
      "The total must be @ cells.",
      "合計を@マスにしてください。",
      "总数应为@格。",
      "Le total doit être de @ cases."
    ]
  ),
  (
    RegExp(
        "^([\\s\\S]*?)각 × ([\\s\\S]*?)줄  ·  한 쪽 ([\\s\\S]*?)장단([\\s\\S]*?)\$"),
    [
      "@ columns × @ lines · @ cycles per page@",
      "@列 × @行 · @周期@",
      "@列 × @行 · @周期@",
      "@ col. × @ lignes · @ cycles@"
    ]
  ),
  (
    RegExp("^([\\s\\S]*?)박 자동 배치 · ([\\s\\S]*?)줄로 변경\$"),
    [
      "Auto layout for @ beats · @ lines",
      "@拍の自動配置 · @行",
      "@拍自动布局 · @行",
      "@ temps · @ lignes"
    ]
  ),
  (
    RegExp("^([\\s\\S]*?)소박에 ([\\s\\S]*?)음으로 입력했습니다\\.\$"),
    [
      "@ subdivisions · @ notes",
      "@分割 · @音",
      "@等分 · @个音",
      "@ subdivisions · @ notes"
    ]
  ),
  (
    RegExp("^각 음을 ([\\s\\S]*?)박으로 나눴습니다\\.\$"),
    [
      "Each note now lasts @ beats.",
      "各音を@拍にしました。",
      "各音已设为@拍。",
      "Durée de chaque note : @ temps."
    ]
  ),
  (
    RegExp(
        "^([\\s\\S]*?) / ([\\s\\S]*?)쪽  ·  ([\\s\\S]*?) × ([\\s\\S]*?) mm\$"),
    [
      "@ / @ · @ × @ mm",
      "@ / @ · @ × @ mm",
      "@ / @ · @ × @ mm",
      "@ / @ · @ × @ mm"
    ]
  ),
  (
    RegExp("^한 옥타브 내리기 · ([\\s\\S]*?) ↓\$"),
    [
      "Octave down · @ ↓",
      "1オクターブ下げる · @ ↓",
      "降低八度 · @ ↓",
      "Octave inférieure · @ ↓"
    ]
  ),
  (
    RegExp("^한 옥타브 올리기 · ([\\s\\S]*?) ↑\$"),
    [
      "Octave up · @ ↑",
      "1オクターブ上げる · @ ↑",
      "升高八度 · @ ↑",
      "Octave supérieure · @ ↑"
    ]
  ),
  (
    RegExp("^페이지 범위  ·  총 ([\\s\\S]*?)쪽\$"),
    ["Page range · @ pages", "ページ範囲 · 全@ページ", "页面范围 · 共@页", "Plage · @ pages"]
  ),
  (
    RegExp("^재생 또는 저장 실패 · ([\\s\\S]*?)\$"),
    [
      "Playback or save failed · @",
      "再生・保存失敗 · @",
      "播放或保存失败 · @",
      "Lecture ou enregistrement impossible · @"
    ]
  ),
  (
    RegExp("^정간보 편집기  ·  ([\\s\\S]*?)\$"),
    [
      "Jeongganbo editor · @",
      "井間譜エディター · @",
      "井间谱编辑器 · @",
      "Éditeur de jeongganbo · @"
    ]
  ),
  (
    RegExp("^([\\s\\S]*?) 파일을 저장했습니다\\.\$"),
    ["Saved file: @", "@を保存しました。", "已保存文件 @", "Fichier enregistré : @"]
  ),
  (
    RegExp("^첫 각  ·  ([\\s\\S]*?)박 선택\$"),
    [
      "First column · Beat @ selected",
      "最初の列 · @拍目",
      "首列 · 第@拍",
      "Première colonne · Temps @"
    ]
  ),
  (
    RegExp("^대강 나누기 · ([\\s\\S]*?)정간\$"),
    ["Beat groups · @ cells", "拍のグループ · @マス", "节拍分组 · @格", "Groupes · @ cases"]
  ),
  (
    RegExp("^정간 ([\\s\\S]*?)열 ([\\s\\S]*?)행, ([\\s\\S]*?)박, ([\\s\\S]*?)\$"),
    [
      "Grid column @, row @, @ beats, @",
      "@列@行、@拍、@",
      "第@列第@行，@拍，@",
      "Col. @, ligne @, @ temps, @"
    ]
  ),
  (
    RegExp("^정간 영역 너비 ([\\s\\S]*?)%\$"),
    ["Grid width @%", "グリッド幅 @%", "网格宽度 @%", "Largeur de grille @ %"]
  ),
  (
    RegExp("^정간 영역 높이 ([\\s\\S]*?)%\$"),
    ["Grid height @%", "グリッド高さ @%", "网格高度 @%", "Hauteur de grille @ %"]
  ),
  (
    RegExp("^새 악보 만들기  ([\\s\\S]*?)\$"),
    ["Create score @", "楽譜を作成 @", "创建乐谱 @", "Nouvelle partition @"]
  ),
  (
    RegExp("^저장 위치  ·  ([\\s\\S]*?)\$"),
    ["Save to · @", "保存先 · @", "保存位置 · @", "Dossier · @"]
  ),
  (
    RegExp("^([\\s\\S]*?)음 · 한 옥타브 ([\\s\\S]*?)\$"),
    [
      "@ notes · One octave @",
      "@音 · 1オクターブ@",
      "@个音 · 一个八度@",
      "@ notes · Une octave @"
    ]
  ),
  (
    RegExp("^현재 정간 · ([\\s\\S]*?)소박\$"),
    [
      "Current cell · @ subdivisions",
      "現在のマス · @分割",
      "当前格 · @等分",
      "Case · @ subdivisions"
    ]
  ),
  (
    RegExp("^문서 저장     ([\\s\\S]*?)\$"),
    ["Save document @", "保存 @", "保存 @", "Enregistrer @"]
  ),
  (
    RegExp("^([\\s\\S]*?)쪽 · ([\\s\\S]*?)각 · ([\\s\\S]*?)정간\$"),
    [
      "Page @ · Column @ · Cell @",
      "@ページ · @列 · @マス",
      "第@页 · 第@列 · 第@格",
      "Page @ · Col. @ · Case @"
    ]
  ),
  (
    RegExp("^재생 완료  ·  ([\\s\\S]*?)\$"),
    ["Playback complete · @", "再生終了 · @", "播放完成 · @", "Lecture terminée · @"]
  ),
  (
    RegExp("^([\\s\\S]*?)줄 첫 각 오른쪽\$"),
    [
      "Line @, right of first column",
      "@行目の最初の列の右",
      "第@行首列右侧",
      "Ligne @, à droite de la première colonne"
    ]
  ),
  (
    RegExp("^([\\s\\S]*?) / ([\\s\\S]*?)쪽 준비 중\$"),
    [
      "Preparing page @ / @",
      "@ / @ページ準備中",
      "正在准备第@页，共@页",
      "Préparation de la page @ sur @"
    ]
  ),
  (
    RegExp("^장단 기호 ([\\s\\S]*?)행 ([\\s\\S]*?)박\$"),
    [
      "Drum mark · Row @ · Beat @",
      "打奏記号 @行 @拍",
      "鼓点 第@行 第@拍",
      "Frappe · Ligne @ · Temps @"
    ]
  ),
  (
    RegExp("^([\\s\\S]*?) · 높이 조절\$"),
    ["@ · Resize height", "@・高さを調整", "@ · 调整高度", "@ · Ajuster la hauteur"]
  ),
  (
    RegExp("^([\\s\\S]*?) · 너비 조절\$"),
    ["@ · Resize width", "@・幅を調整", "@ · 调整宽度", "@ · Ajuster la largeur"]
  ),
  (
    RegExp("^([\\s\\S]*?)페이지 편집 중\$"),
    ["Editing page @", "@ページを編集中", "正在编辑第@页", "Page @ en cours"]
  ),
  (
    RegExp("^소박 설정 · ([\\s\\S]*?)\$"),
    ["Subdivisions · @", "分割数 · @", "分拍 · @", "Subdivisions · @"]
  ),
  (
    RegExp("^선택한 소박  ([\\s\\S]*?)\$"),
    ["Selected subdivision @", "選択した区分 @", "所选分拍 @", "Subdivision @"]
  ),
  (
    RegExp("^용지 설정 · ([\\s\\S]*?)\$"),
    ["Page setup · @", "用紙設定 · @", "纸张设置 · @", "Papier · @"]
  ),
  (RegExp("^도움말     ([\\s\\S]*?)\$"), ["Help @", "ヘルプ @", "帮助 @", "Aide @"]),
  (
    RegExp("^([\\s\\S]*?) · ([\\s\\S]*?)번째 정간\$"),
    ["@ · Cell @", "@ · @マス目", "@ · 第@格", "@ · Case @"]
  ),
  (
    RegExp("^\n모눈 ([\\s\\S]*?) · ([\\s\\S]*?) ([\\s\\S]*?)\$"),
    ["MONUN @ · @ @", "MONUN @ · @ @", "MONUN @ · @ @", "MONUN @ · @ @"]
  ),
  (
    RegExp("^검색 결과 ([\\s\\S]*?)개\$"),
    ["@ results", "@件", "@条结果", "@ résultats"]
  ),
  (
    RegExp("^각 소박: ([\\s\\S]*?)박\$"),
    ["Each subdivision: @ beats", "各区分 @拍", "每个分拍 @拍", "Durée : @ temps"]
  ),
  (
    RegExp("^([\\s\\S]*?)박 율명 편집\$"),
    [
      "Edit pitch · @ beats",
      "音名編集 · @拍",
      "编辑音名 · @拍",
      "Modifier la note · @ temps"
    ]
  ),
  (
    RegExp("^([\\s\\S]*?) / ([\\s\\S]*?) 페이지\$"),
    ["@ / @ pages", "@ / @ページ", "@ / @页", "@ / @ pages"]
  ),
  (
    RegExp("^([\\s\\S]*?), ([\\s\\S]*?)행, ([\\s\\S]*?)정간\$"),
    ["@, row @, @ cells", "@、@行、@マス", "@，第@行，@格", "@, ligne @, @ cases"]
  ),
  (
    RegExp("^검색 결과 ([\\s\\S]*?)개\$"),
    ["@ results", "@件", "@条结果", "@ résultats"]
  ),
  (
    RegExp("^([\\s\\S]*?)각 장단 설정\$"),
    ["Rhythm in column @", "@列のリズム設定", "第@列节奏", "Rythme de la colonne @"]
  ),
  (
    RegExp("^\n최근 오류\n([\\s\\S]*?)\$"),
    ["Recent errors: @", "最近のエラー：@", "最近的错误：@", "Erreurs récentes : @"]
  ),
  (RegExp("^받는 사람  ([\\s\\S]*?)\$"), ["To: @", "宛先 @", "收件人 @", "À : @"]),
  (
    RegExp("^([\\s\\S]*?)줄 ([\\s\\S]*?)각 왼쪽\$"),
    [
      "Line @, left of column @",
      "@行@列の左",
      "第@行第@列左侧",
      "Ligne @, à gauche de la colonne @"
    ]
  ),
  (
    RegExp("^([\\s\\S]*?) · ([\\s\\S]*?)페이지\$"),
    ["@ · @ pages", "@ · @ページ", "@ · @页", "@ · @ pages"]
  ),
  (
    RegExp("^([\\s\\S]*?)줄 ([\\s\\S]*?)장단 ([\\s\\S]*?)박\$"),
    [
      "Line @ · Cycle @ · Beat @",
      "@行 · @周期 · @拍",
      "第@行 · 第@周期 · 第@拍",
      "Ligne @ · Cycle @ · Temps @"
    ]
  ),
  (
    RegExp("^여백 ([\\s\\S]*?) mm\$"),
    ["Margin @ mm", "余白 @ mm", "边距 @ mm", "Marge @ mm"]
  ),
  (
    RegExp("^1/([\\s\\S]*?)박 × ([\\s\\S]*?)\$"),
    ["1/@ beat × @", "1/@拍 × @", "1/@拍 × @", "1/@ temps × @"]
  ),
  (
    RegExp("^([\\s\\S]*?)  \\|  ([\\s\\S]*?)박\$"),
    ["@ | @ beats", "@ · @拍", "@ · @拍", "@ · @ temps"]
  ),
  (
    RegExp("^([\\s\\S]*?) \\+ 드래그\$"),
    ["@ + drag", "@ + ドラッグ", "@ + 拖动", "@ + glisser"]
  ),
  (
    RegExp("^([\\s\\S]*?)박 · ([\\s\\S]*?)줄\$"),
    ["@ beats · @ lines", "@拍 · @行", "@拍 · @行", "@ temps · @ lignes"]
  ),
  (
    RegExp("^총보 · ([\\s\\S]*?)\$"),
    ["Full score · @", "総譜 · @", "总谱 · @", "Ensemble · @"]
  ),
  (
    RegExp("^([\\s\\S]*?)박 · ([\\s\\S]*?)줄\$"),
    ["@ beats · @ lines", "@拍 · @行", "@拍 · @行", "@ temps · @ lignes"]
  ),
  (RegExp("^내보내기 ([\\s\\S]*?)\$"), ["Export @", "@を書き出す", "导出@", "Exporter @"]),
  (
    RegExp("^분당 ([\\s\\S]*?)정간\$"),
    ["@ cells per minute", "毎分@マス", "每分钟@格", "@ cases par minute"]
  ),
  (
    RegExp("^([\\s\\S]*?)각 왼쪽\$"),
    ["Left of column @", "@列目の左", "第@列左侧", "À gauche de la colonne @"]
  ),
  (RegExp("^([\\s\\S]*?) 복사본\$"), ["@ copy", "@ のコピー", "@ 副本", "Copie de @"]),
  (
    RegExp("^([\\s\\S]*?)개 악보\$"),
    ["@ scores", "楽譜 @件", "@份乐谱", "@ partitions"]
  ),
  (RegExp("^세부박 ([\\s\\S]*?)\$"), ["Sub-beat @", "細分 @", "细分 @", "Division @"]),
  (
    RegExp("^([\\s\\S]*?) · ([\\s\\S]*?)박\$"),
    ["@ · @ beats", "@ · @拍", "@ · @拍", "@ · @ temps"]
  ),
  (
    RegExp("^([\\s\\S]*?) / ([\\s\\S]*?)쪽\$"),
    ["@ / @ pages", "@ / @ページ", "@ / @页", "Page @ sur @"]
  ),
  (
    RegExp("^글자 ([\\s\\S]*?)\$"),
    ["Font size @", "文字サイズ @", "字号 @", "Taille @"]
  ),
  (
    RegExp("^([\\s\\S]*?)열 ([\\s\\S]*?)행\$"),
    ["Column @ · Row @", "@列 @行", "第@列 第@行", "Col. @ · Ligne @"]
  ),
  (RegExp("^1/([\\s\\S]*?)박\$"), ["1/@ beat", "1/@拍", "1/@拍", "1/@ temps"]),
  (RegExp("^([\\s\\S]*?) 삭제\$"), ["Remove @", "@を削除", "删除@", "Supprimer @"]),
  (RegExp("^([\\s\\S]*?)대강\$"), ["@ groups", "@グループ", "@组", "@ groupes"]),
  (
    RegExp("^([\\s\\S]*?)소박\$"),
    ["@ subdivisions", "@分割", "@等分", "@ subdivisions"]
  ),
  (RegExp("^([\\s\\S]*?)파트\$"), ["Part @", "パート@", "声部@", "Partie @"]),
  (RegExp("^([\\s\\S]*?)정간\$"), ["@ cells", "@マス", "@格", "@ cases"]),
  (RegExp("^([\\s\\S]*?)분박\$"), ["@ divisions", "@分割", "@等分", "@ divisions"]),
  (RegExp("^([\\s\\S]*?)박\$"), ["@ beats", "@拍", "@拍", "@ temps"]),
  (RegExp("^([\\s\\S]*?)줄\$"), ["@ lines", "@行", "@行", "@ lignes"]),
  (RegExp("^([\\s\\S]*?)개\$"), ["Count: @", "@個", "@个", "Total : @"]),
  (RegExp("^([\\s\\S]*?)개\$"), ["Count: @", "@個", "@个", "Total : @"])
];
String tr(String key) {
  final i = language.value - 1;
  if (i < 0) return key;
  if (key.endsWith(' · 가로') || key.endsWith(' · 세로'))
    return '${key.substring(0, key.length - 2)}${tr(key.substring(key.length - 2))}';
  final exact = translations[key];
  if (exact != null) return exact[i];
  if (!_hangul.hasMatch(key)) return key;
  for (final (pattern, values) in _patterns) {
    final match = pattern.firstMatch(key);
    if (match == null) continue;
    int n = 0;
    return values[i].replaceAllMapped('@', (_) {
      final part = match.group(++n)!;
      if (pattern.pattern.contains('모서리') ||
          pattern.pattern.contains('조절') ||
          pattern.pattern.contains('여백') ||
          pattern.pattern.contains('용지 설정') ||
          pattern.pattern.contains('번째 정간')) return tr(part);
      if (pattern.pattern.contains('옥타브') || pattern.pattern.contains('한 쪽'))
        return _inner[part]?[i] ?? part;
      return part;
    });
  }
  return key;
}

const _inner = <String, List<String>>{
  '올림': ['up', '上げる', '升高', 'plus haut'],
  '내림': ['down', '下げる', '降低', 'plus bas'],
  '  ·  장단 기호 1각': [
    ' · Rhythm column',
    ' · リズム列',
    ' · 节奏列',
    ' · Colonne rythmique'
  ]
};
String? trMaybe(String? key) => key == null ? null : tr(key);
Future<File> languageFile() async =>
    File('${(await storageRoot()).path}/JeongganboStudio/language.txt');
Future<bool> loadLanguage() async {
  try {
    final i =
        languages.indexOf((await (await languageFile()).readAsString()).trim());
    if (i >= 0) {
      language.value = i;
      return true;
    }
  } catch (_) {}
  return false;
}

Future<void> selectLanguage(BuildContext context, int i) async {
  language.value = i;
  try {
    final f = await languageFile();
    await f.parent.create(recursive: true);
    await f.writeAsString(languages[i], flush: true);
  } catch (_) {
    if (context.mounted)
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: UiLabel('언어 설정을 저장하지 못했습니다.')));
  }
}

class UiLabel extends StatelessWidget {
  final String label;
  const UiLabel(this.label, {super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
      valueListenable: language, builder: (_, i, child) => Text(tr(label)));
}

class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});
  @override
  Widget build(BuildContext context) => PopupMenuButton<int>(
      tooltip: tr('언어'),
      icon: const Icon(Icons.language, size: 20),
      onSelected: (i) => selectLanguage(context, i),
      itemBuilder: (_) => [
            for (int i = 0; i < languages.length; i++)
              CheckedPopupMenuItem(
                  value: i,
                  checked: i == language.value,
                  child: Text(languages[i]))
          ]);
}

class LanguageStart extends StatelessWidget {
  final VoidCallback onDone;
  const LanguageStart(this.onDone, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
          body: Center(
              child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('MONUN', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        const Text('언어 선택 / Language'),
        const SizedBox(height: 12),
        for (int i = 0; i < languages.length; i++)
          TextButton(
              onPressed: () {
                selectLanguage(context, i);
                onDone();
              },
              child: Text(languages[i]))
      ]))));
}
