import 'language.dart';
import 'appearance.dart';
import 'reports.dart';
import 'desktop_keys.dart';
import 'package:material_ui/material_ui.dart';

const _topics = <String, List<(String, String)>>{
  '율명과 소박': [
    ('숨표', '소박을 선택하고 음정의 숨표 버튼을 누르면 선택한 소박의 끝 경계에 표시됩니다. 같은 위치를 다시 누르면 지워지며, 각의 마지막 경계에는 추가하지 않습니다.'),
    ('프로젝트 율명 글꼴', '편집 중 정간 배열에서 율명 글꼴을 선택하세요. 원본 파일에 저장되며 미리보기와 이미지·인쇄 내보내기에 적용됩니다. 전용 시김새 기호의 글꼴은 유지됩니다.'),
    ('정간 설정과 음정', '정간 설정에서 소박을 나누고 음정에서 음역과 율명을 선택합니다.'),
    (
      '장단 · 장구 고법',
      '음정 아래 장단에서 덩표, 쿵표, 덕표, 기덕표 등을 선택합니다. 자동일 때 빈칸에는 장단 기호가 들어가고 같은 자리에 다시 누르면 장단 기호가 바뀝니다. 음정이 있으면 오른쪽에 붙입니다. 기타 장단은 글꼴에서 이름을 추정한 기호입니다.'
    ),
    (
      '시김새와 악상기호',
      '두 도구는 검색과 삽입 위치를 따로 기억합니다. 앞시김새와 뒷시김새는 시김새에서, 셈여림과 시가는 악상기호에서 찾으세요.'
    ),
    (
      '요성표와 겹요성표',
      '음을 누르고 시김새 → 율명 옆에서 기호를 고르세요. 정간 바깥에 넣으려면 시김새 → 행간에서 기호를 고른 다음 원하는 소박 옆 여백을 누르세요. 덧길이표·반길이표 등 악상기호도 율명 옆 또는 행간을 선택할 수 있습니다. Esc로 배치를 취소할 수 있습니다.'
    ),
    (
      '행간 기호 입력',
      '행간을 우클릭하거나 길게 눌러 기호를 고르고 넣기를 누르세요. 행간 문자 입력은 한 번 클릭하세요. 한 정간이 여러 소박으로 나뉘면 각 소박 옆 영역에 독립적으로 넣을 수 있습니다. 세부박은 음악 시간 순서대로 배치됩니다. 기호를 끌어서 옮기거나 클릭해서 크기(20~240%)를 바꾸거나 삭제하세요.'
    ),
    (
      '요성 물결선',
      '시김새 → 행간 → 요성 물결선 그리기에서 행간을 따라 위아래로 끌면 소박 단위로 시작하거나 끝나는 물결선을 그릴 수 있습니다. 물결선을 누르면 길이를 조절할 수 있습니다.'
    ),
    (
      '음역 선택',
      '배탁성, 탁성, 중성, 청성, 중청성 순서입니다. 하배황종과 하배황은 㣴, 중청태는 㳲, 청협종은 浹으로 표시됩니다. 중려와 청태주를 따로 넣을 때는 중 청태처럼 띄어 쓰세요.'
    ),
    (
      '한글로 입력하기',
      '바로 입력을 켜고 정간을 클릭하세요. 황 또는 황종을 입력하면 黃으로 미리 보입니다. Enter로 확정한 뒤 다음 음을 입력하세요.'
    ),
    (
      '여러 음을 한 번에 입력하기',
      '음정 아래 음표와 가로줄 아이콘으로 여러 음 모아 입력을 켭니다. 3소박 중 한 칸에 황 태를 입력하면 각각 1/6박, 황 태 중을 입력하면 각각 1/9박이 됩니다.'
    ),
    (
      '네 음의 길이 정하기',
      '네 음을 한꺼번에 입력하면 한 정간의 기본 소박을 먼저 고르고 음을 묶습니다. 3소박에서 黃 │ 太 仲 │ 林을 선택하면 둘째 소박만 둘로 나뉩니다.'
    ),
    (
      '시김새 넣기',
      '음을 선택하고 시김새 이름을 검색한 뒤 기호를 누르세요. 추가한 기호마다 좌우 위치와 크기(20~240%)를 따로 조절할 수 있습니다.'
    ),
    (
      '다음 칸으로 자동 이동',
      '율명 버튼으로 연속 입력하려면 음정 아래 오른쪽 화살표(⇥)를 누르세요. 각 음에 시김새를 바로 넣으려면 꺼 두세요.'
    ),
  ],
  '악보 구성과 대강': [
    (
      '내보내기와 원본 열기',
      '더 보기 → 내보내기에서 PDF, 한글(HWPX), PNG, JPG, SVG, MIDI, WAV, 모눈 원본을 저장하세요. 이미지는 여러 쪽을 ZIP으로 묶습니다. 한글은 쪽별 그림 문서입니다. .monun은 내 문서의 원본 열기 버튼으로 새 사본을 만듭니다.'
    ),
    (
      '오류 제보와 기능 제안',
      '도움말 상단의 제보 버튼에서 내용을 확인하고 메일 앱으로 전송하세요. 화면을 첨부하면 초안을 저장하여 지원하는 메일 앱에서 보낼 수 있습니다.'
    ),
    (
      '창 추가',
      '창을 끌거나 ‘위치 찍기’를 누르고 지면을 클릭하세요. 방향키로 0.25 mm씩, Shift와 함께 2 mm씩 움직입니다. ‘위치와 크기’에서는 mm로 입력합니다. 고정한 악곡명은 고정을 해제하면 옮길 수 있습니다.'
    ),
    (
      '한 장에 여러 줄 배치',
      '줄 배치에서 10박, 6박, 4박을 누르면 자동으로 2줄, 3줄, 4줄이 됩니다. 아래 단추로 줄 수를 바꿀 수 있습니다. 각 줄은 오른쪽에서 왼쪽으로 진행합니다. 한 쪽에 이미 써 둔 음이 있으면 적용 전 삭제 안내를 확인하세요.'
    ),
    (
      '화면 크기와 페이지',
      '하단에서 페이지를 넘기거나 추가하세요. 크기 슬라이더는 화면만 확대하거나 축소합니다. 상단 숫자 아이콘으로 페이지 번호를 켜고 끕니다.'
    ),
    (
      '여백 손잡이',
      '정간 영역을 선택하고 회색 손잡이를 끌어 위아래 여백과 첫 행 앞 여백을 조절하세요. Ctrl을 누르고 끌면 위아래 높이가 비슷할 때 같은 높이로 맞춰집니다. 키 없이 끌면 자유롭게 움직입니다.'
    ),
    (
      '악곡명란',
      '악보 구성 → 창에서 악곡명란 · 구분선 고정을 켜세요. 악보 제목이 오른쪽 세로쓰기 칸에 들어갑니다. 제목을 클릭해 문구와 서식을 바꾸거나 세로선의 양방향 화살표를 좌우로 끌어 악곡명 칸의 너비를 조절하세요. 위아래 여백과 줄 사이 여백은 구분선에서 끝납니다.'
    ),
    (
      '한 각의 박 수와 줄 배치',
      '한 각은 위에서 아래로 읽는 세로 한 열입니다. 한 줄은 오른쪽에서 왼쪽으로 진행하고, 다음 줄은 다시 오른쪽에서 시작합니다. 새 악보 설정에서 한 각의 정간 수와 한 줄의 각 수를 정하세요.'
    ),
    (
      '자동 배치와 줄 사이 여백',
      '악보 구성 → 줄 배치에서 자동을 누르면 1~4박은 4줄, 5~6박은 3줄, 7~10박은 2줄, 11박 이상은 1줄이 됩니다. 1~4줄 중 직접 고를 수도 있습니다. 여러 줄일 때는 줄 사이 여백을 조절하거나 빈칸에 글을 넣을 수 있습니다.'
    ),
    (
      '5각씩 10장단 배치하기',
      '한 각의 정간 수를 6으로, 한 줄의 각 수를 5로 정합니다. 악보 구성 → 줄 배치에서 2줄을 선택하면 1~5장단은 윗줄, 6~10장단은 아랫줄에 들어갑니다.'
    ),
    (
      '첫 각에 장단 기호 넣기',
      '악보 구성 → 장단 → 장단 추가를 누르세요. 현재 페이지 맨 위 오른쪽에 기호 전용 각이 하나 생깁니다. 장단 기호 입력 또는 각 안의 정간을 누르고 기호를 고르세요. 입력할 때마다 다음 박으로 넘어갑니다. 적용을 누르면 저장됩니다.'
    ),
    (
      '악보 구성 설정 접기',
      '제목이나 화살표를 누르면 해당 항목을 접거나 펼칩니다. 악보 구성 설정 오른쪽의 두 버튼으로 모두 접거나 모두 펼칠 수 있습니다.'
    ),
    (
      '정간 크기와 위치',
      '새 악보 설정에서 미리보기를 눌러 악보 구성을 여세요. 정간 영역과 텍스트는 안쪽을 끌어 옮깁니다. 양옆 손잡이로 너비를, 위아래 손잡이로 높이를 마우스 움직임에 맞춰 조절하세요. Ctrl을 누를 때만 정렬 맞춤이 작동합니다. 모서리는 자유롭게 조절하고 Shift를 누른 채 끌면 가로세로 비율이 유지됩니다. 대곡명란과 악곡명란 사이 회색 경계 손잡이를 좌우로 끌면 두 창이 공용선을 기준으로 함께 조절됩니다.'
    ),
    ('악보 구성 확대·이동', '하단 슬라이더로 25~300% 확대·축소합니다. 확대하면 손 도구를 선택하거나 Space를 누른 채 끌어 지면을 탐색할 수 있습니다. 트랙패드 두 손가락 이동과 확대도 지원합니다. % 표시를 누르면 원래 화면으로 돌아옵니다.'),
    (
      '대강 나누기',
      '＋와 −로 대강 수를 정하고 회색 손잡이를 위아래로 끌어 경계를 옮기세요. 각 줄에 같은 대강이 적용되며 첫 각 오른쪽의 빈칸은 나누지 않습니다. 20정간에서 6·4·4·6으로 나누려면 6, 10, 14번째 정간 뒤에 선을 둡니다.'
    ),
    (
      '보조선과 대칭',
      '자동 맞춤을 켠 상태에서 Ctrl을 누르고 끌면 다른 영역의 가장자리와 중심에 맞춰집니다. 좌우 대칭 복제는 원본을 남기고 반대편에 사본을 만듭니다.'
    ),
    (
      '첫 행과 위아래 여백',
      '악보 구성에서 정간 영역을 선택하고 첫 행 앞 여백과 위아래 높이를 조절하세요. 편집 중에는 악보 구성 → 행간과 여백에서 조절합니다. 페이지 번호는 편집 화면에서 현재 쪽만 켜고 끌 수 있습니다.'
    ),
    (
      '악보 위에 텍스트 배치',
      '악보 구성에서 텍스트 입력은 오른쪽 세로쓰기로 시작합니다. 위치와 크기를 지정해 텍스트 입력을 선택하면 악보 위를 누르거나 드래그할 수 있습니다. 가로로 넓게 그리면 가로쓰기, 세로로 길게 그리면 세로쓰기가 됩니다. 편집 중 텍스트 잠금을 켜면 글 아래의 정간을 선택할 수 있습니다.'
    ),
    ('가사와 기호 공간', '악보 구성 → 행간과 여백에서 행간 너비를 정하세요. 특정 각만 넓힐 때는 각별 행간 너비를 이용하세요.'),
  ],
  '텍스트 입력': [
    (
      '가사와 주석',
      '텍스트 입력으로 만든 문구는 정간과 별개로 움직입니다. 기존 문구를 열고 복제 및 순서에서 독립 텍스트로 복제하면 원본은 그대로 남고 편집 중인 서식과 내용이 복사됩니다. 겹친 문구는 맨 앞이나 맨 뒤로 보내세요.'
    ),
    (
      '빈 곳에 쓰기와 이동',
      '위아래 여백이나 행간, 정간 영역 밖의 빈 지면을 누르세요. 텍스트 이동을 켜면 갈색 영역을 끌어 자동 맞춤 없이 이동할 수 있습니다. 이동을 끄면 클릭으로 문구를 편집합니다.'
    ),
    (
      '텍스트 보조선과 자동 맞춤',
      '문구를 끌면 갈색 테두리와 지면 보조선이 나타납니다. 붉은색 선은 가까운 정렬 기준입니다. 텍스트 입력 옆 격자 아이콘에서 보조선과 자동 맞춤을 따로 켜거나 끄세요. Option 키를 누르고 끌면 자동 맞춤을 잠시 해제합니다.'
    ),
    (
      '곡명과 가사 넣기',
      '텍스트 입력을 누르거나 행간의 빈 곳을 클릭하세요. 악보 구성에서는 텍스트를 두 번 클릭하고, 편집 화면에서는 한 번 클릭해 고칩니다.'
    ),
    (
      '글꼴과 색상',
      '기본 색상 셀 또는 색상 디스크로 선택하고 HEX 코드도 입력할 수 있습니다. 사용자 글꼴 추가로 TTF·OTF를 가져오세요. 글자 굵기와 자간을 독립적으로 조절할 수 있습니다.'
    ),
    ('강조와 하이라이트', '굵게, 기울임, 밑줄, 취소선을 조합하세요. 하이라이트 불투명도는 슬라이더 또는 0~100% 숫자로 조절합니다. 금지 표시를 누르면 배경색이 사라집니다.'),
    (
      '비틀기와 회전',
      '비틀기는 글자를 좌우로 기울이고 회전은 문구 전체를 돌립니다. 글자가 너무 작아지면 위치와 영역 크기에서 너비나 높이를 늘리세요.'
    ),
    ('세로쓰기', '줄바꿈하면 왼쪽에 새 열이 생깁니다. 세로쓰기에서는 밑줄이 글자 왼편의 세로선으로 표시됩니다.'),
  ],
  '재생과 조율': [
    (
      '총보와 파트보',
      '악보 형식에서 2~6파트를 고릅니다. 각 파트를 눌러 음을 입력하세요. 듣기에서는 함께 듣거나 한 파트만 고르고, 내보내기에서는 총보 전체 또는 파트보를 선택하세요.'
    ),
    (
      '악보 재생',
      '상단 ▶에서 전체, 현재 쪽, 선택한 정간부터 끝까지, 현재 각을 고릅니다. 입력 중인 음은 Enter로 확정하세요. 1분에 지나가는 정간 수로 빠르기를 정합니다.'
    ),
    (
      '황종 조율',
      '향악 E♭4와 아악·당악 C4는 A4=440 Hz 기준입니다. 반음 단추 또는 80~880 Hz 직접 입력으로 바꾼 뒤 황종 듣기로 비교하세요. 설정 적용을 누르면 문서에 저장됩니다. 율명 간격은 12평균율입니다.'
    ),
    (
      '분박 모양과 각별 장단',
      '왼쪽 정간 설정에서 2분박·3분박 기보 예를 선택하세요. 숫자는 음의 순서이고 가로줄은 앞 음의 연장입니다. 각별 장단에서 한 각에 적용할 대강의 길이를 3+2+2+3처럼 입력합니다. 지면의 정간 수 안에서 조절합니다.'
    ),
    (
      '장구와 요성',
      '첫 장단 열의 타점을 각마다 반복합니다. 짧은 각에서는 남는 박을 건너뜁니다. 빈칸은 무음이며 －는 앞 음을 잇습니다. 요성·겹요성은 음높이 흔들기로 근사합니다. 다른 시김새는 눈으로만 표시됩니다.'
    ),
    (
      'WAV와 MIDI',
      'WAV는 들리는 음색을 담습니다. 한 번에 15분까지 만들 수 있습니다. MIDI는 표준 악기 번호, 음표, 장구용 타악기 채널, 빠르기와 조율 정보를 담고 요성은 생략합니다.'
    ),
    (
      '녹음 출처',
      '국립국악원 〈국악기 디지털 음원〉 단음 · 공공누리 제1유형. 12개 음색과 장구에 사용한 원본 및 편집 내역은 듣기 → 음원 출처에서 확인하세요.'
    )
  ],
  '문서 관리': [
    ('화면 테마', '도움말 오른쪽의 모눈 설정에서 백, 묵, 소목 또는 시스템 설정을 고르세요. 인쇄는 흰 용지로 표시됩니다.'),
    (
      '저장과 백업',
      '기기에 자동 저장됩니다. 편집을 끝낼 때 ‘저장 안 함’을 고르면 마지막 직접 저장 시점으로 돌아갑니다. 직접 저장한 적이 없으면 열었을 때로 돌아갑니다.'
    ),
    (
      '페이지 불러오기',
      '편집 화면에서 페이지 데이터 불러오기를 누르고 복사한 JSON을 붙여 넣으세요. 현재 페이지가 바뀌므로 빈 페이지에서 시작하는 것을 권장합니다.'
    ),
  ]
};

class HelpButton extends StatelessWidget {
  const HelpButton({super.key});
  @override
  Widget build(BuildContext context) => IconButton(
      tooltip: trMaybe('도움말'),
      onPressed: () => openHelp(context),
      icon: const Icon(Icons.help_outline));
}

typedef _Entry = ({String label, String detail, String keys});
List<_Entry> _shortcuts(DesktopKeys d) {
  final win = d == DesktopKeys.windows;
  final key = d.chord, alt = d.altName;
  _Entry row(String name, String keys, String body) =>
      (label: tr(name), keys: tr(keys), detail: tr(body));
  return [
    row('실행 취소', key('Z'), '현재 화면에서 마지막 작업을 되돌립니다.'),
    row('다시 실행', win ? 'Ctrl+Y  /  Ctrl+Shift+Z' : '⌘ Shift Z',
        '되돌린 작업을 다시 적용합니다.'),
    row('저장', key('S'), '현재 악보를 이 기기에 저장합니다.'),
    row('새 악보 · 새 폴더', win ? 'Ctrl+N  /  Ctrl+Shift+N' : '⌘ N  /  ⌘ Shift N',
        '내 문서에서 새 악보나 폴더를 만듭니다.'),
    row('복제', key('D'), '편집 중에는 현재 페이지를, 악보 구성에서는 선택한 문구를 복제합니다.'),
    row('원본 열기', key('O'), '내 문서에서 모눈 파일을 열어 새 사본을 만듭니다.'),
    row('내보내기', key('E'), '악보 편집에서 파일 형식과 쪽 범위를 선택합니다.'),
    row('인쇄 미리보기', key('P'), '좌우 방향키로 페이지를 넘기고 Esc로 닫습니다.'),
    row('편집 도구 접기 · 펼치기', key('\\'), '왼쪽 편집 도구 전체를 숨기거나 다시 엽니다.'),
    row('이전 쪽 · 다음 쪽', 'Page Up  /  Page Down', '악보와 인쇄 미리보기에서 페이지를 넘깁니다.'),
    row(
        '확대 · 축소 · 100%',
        win ? 'Ctrl + +  /  Ctrl + −  /  Ctrl+0' : '⌘ +  /  ⌘ −  /  ⌘ 0',
        '악보 위에서 ${d.main} 키와 마우스 휠을 함께 써도 됩니다. ${key("=")} 키로도 확대할 수 있습니다.'),
    row(
        '굵게 · 기울임 · 밑줄',
        win ? 'Ctrl+B  /  Ctrl+I  /  Ctrl+U' : '⌘ B  /  ⌘ I  /  ⌘ U',
        '텍스트 입력창에서 문구 전체의 서식을 바꿉니다.'),
    row('옥타브 올리기 · 내리기', win ? 'Alt+↑  /  Alt+↓' : 'Option ↑  /  Option ↓',
        '선택한 음, 소박 또는 정간 전체에 적용합니다.'),
    row('이전 음 · 다음 음', '↑  /  ↓', '한 정간 안의 세부 음까지 차례로 이동합니다.'),
    row('옆 각으로 이동', '←  /  →', '옆 각에서 같은 시점의 음을 선택합니다.'),
    row('다음 소박 · 이전 소박', 'Enter  /  Shift+Enter', '입력한 음을 확정하고 이동합니다.'),
    row('바로 입력 · 입력 취소', 'I  /  Esc', '입력창으로 이동하거나 입력을 취소하고 악보로 돌아갑니다.'),
    row('율명 편집', 'F2', '선택한 음의 율명을 수정합니다. 정간을 길게 눌러도 됩니다.'),
    row('소박 나누기 · 합치기', '2  /  3  /  M', '선택한 정간이나 소박을 2등분, 3등분하거나 다시 합칩니다.'),
    row('지속표 · 쉼표', 'Space  /  R', '기호를 입력하고 다음 칸으로 이동합니다.'),
    row('음과 시김새 삭제', win ? 'Delete  /  Backspace' : 'Delete  /  ⌫',
        '선택한 음과 그 음에 붙인 시김새를 지웁니다.'),
    row('비율 유지', 'Shift + 모서리 드래그', '악보 구성에서 정간 영역이나 문구의 원래 비율을 유지합니다.'),
    row('자동 맞춤 잠시 해제', '$alt + 드래그', '정렬 기준을 무시하고 원하는 위치와 크기로 조절합니다.'),
    row('도움말', win ? 'F1  /  Ctrl+/' : 'F1  /  ⌘ /',
        '내 문서, 새 악보 설정, 악보 구성, 악보 편집에서 도움말을 엽니다.'),
  ];
}

Future<void> openHelp(BuildContext context) async {
  await showDialog<void>(context: context, builder: (_) => const _Guide());
}

class _Guide extends StatefulWidget {
  const _Guide();
  @override
  State<_Guide> createState() => _GuideState();
}

class _GuideState extends State<_Guide> {
  var layout = DesktopKeys.device;
  String topic = '단축키', query = '';
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  String normalized(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[\s+]'), '')
      .replaceAll('control', 'ctrl')
      .replaceAll('컨트롤', 'ctrl')
      .replaceAll('커맨드', '⌘')
      .replaceAll('cmd', '⌘')
      .replaceAll('시프트', 'shift')
      .replaceAll('옵션', '⌥')
      .replaceAll('알트', 'alt')
      .replaceAll('command', '⌘')
      .replaceAll('option', '⌥')
      .replaceAll('−', '-');
  @override
  Widget build(BuildContext context) {
    final p = context.studio;
    final entries = <String, List<_Entry>>{
      '단축키': _shortcuts(layout),
      for (final e in _topics.entries)
        e.key: [
          for (final it in e.value)
            (
              label: tr(it.$1),
              detail: tr(it.$2).replaceAll('Option', layout.altName),
              keys: ''
            )
        ],
    };
    final hits = [
      for (final e in entries.entries)
        for (final it in e.value)
          if (query.isEmpty
              ? e.key == topic
              : normalized('${tr(e.key)} ${it.label} ${it.detail} ${it.keys}')
                  .contains(normalized(query)))
            it
    ];
    final small = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: p.muted, height: 1.5);
    return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        backgroundColor: p.panel,
        child: SizedBox(
            width: 670,
            height: 650,
            child: LayoutBuilder(builder: (context, c) {
              final tight = c.maxWidth < 505;
              final compact = c.maxHeight < 435;
              return Padding(
                  padding: EdgeInsets.fromLTRB(
                      tight ? 12 : 22, compact ? 6 : 16, tight ? 12 : 22, 10),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Expanded(
                              child: Text(tr('도움말'),
                                  style: TextStyle(
                                      color: p.ink,
                                      fontSize: tight ? 16 : 20,
                                      fontWeight: FontWeight.w700))),
                          if (tight)
                            IconButton(
                                tooltip: trMaybe('오류 제보 및 의견 보내기'),
                                onPressed: () => report(context),
                                icon: const Icon(Icons.feedback_outlined))
                          else
                            TextButton.icon(
                                key: const ValueKey('feedback'),
                                onPressed: () => report(context),
                                icon: const Icon(Icons.feedback_outlined,
                                    size: 18),
                                label: Text(tr('오류 제보'))),
                          Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                  color: p.keyCap,
                                  borderRadius: BorderRadius.circular(10)),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (final d in DesktopKeys.values)
                                      Semantics(
                                          selected: d == layout,
                                          child: TextButton(
                                              key: ValueKey('help-${d.name}'),
                                              style: TextButton.styleFrom(
                                                  tapTargetSize:
                                                      MaterialTapTargetSize
                                                          .shrinkWrap,
                                                  backgroundColor: d == layout
                                                      ? p.accent
                                                      : null,
                                                  foregroundColor: d == layout
                                                      ? p.contrast
                                                      : p.ink,
                                                  minimumSize:
                                                      Size(tight ? 56 : 88, 32),
                                                  padding: EdgeInsets.symmetric(
                                                      horizontal:
                                                          tight ? 6 : 14),
                                                  shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8))),
                                              onPressed: () =>
                                                  setState(() => layout = d),
                                              child: Text(d.label,
                                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))))
                                  ])),
                          SizedBox(width: tight ? 2 : 12),
                          IconButton(
                              tooltip: trMaybe('닫기'),
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close_rounded, size: 20))
                        ]),
                        SizedBox(height: compact ? 4 : 14),
                        TextField(
                            key: const ValueKey('help-search'),
                            controller: search,
                            decoration: InputDecoration(
                                isDense: true,
                                hintText: trMaybe('기능이나 단축키 검색'),
                                prefixIcon: const Icon(Icons.search, size: 20),
                                suffixIcon: query.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: trMaybe('검색 지우기'),
                                        icon: const Icon(Icons.cancel_outlined,
                                            size: 17),
                                        onPressed: () {
                                          search.clear();
                                          setState(() => query = '');
                                        })),
                            onChanged: (v) => setState(() => query = v.trim())),
                        if (query.isEmpty)
                          SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(children: [
                                for (final k in entries.keys)
                                  TextButton(
                                      onPressed: () =>
                                          setState(() => topic = k),
                                      style: TextButton.styleFrom(
                                          foregroundColor:
                                              topic == k ? p.accent : p.muted,
                                          padding: EdgeInsets.symmetric(
                                              horizontal: tight ? 7 : 11)),
                                      child: Text(tr(k),
                                          style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: topic == k
                                                  ? FontWeight.w800
                                                  : FontWeight.w500)))
                              ]))
                        else
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Text(tr('검색 결과 ${hits.length}개'),
                                  style: small)),
                        Divider(height: 1, color: p.divider),
                        if (topic == '단축키' && query.isEmpty && !compact)
                          Padding(
                              padding:
                                  const EdgeInsets.only(top: 10, bottom: 3),
                              child: Text(
                                  tr(layout == DesktopKeys.mac
                                      ? 'Mac에서는 ⌘와 Option을 사용합니다. 율명 입력 중에는 Esc로 악보에 돌아갑니다.'
                                      : 'Windows에서는 Ctrl과 Alt를 사용합니다. 율명 입력 중에는 Esc로 악보에 돌아갑니다.'),
                                  style: small)),
                        Expanded(
                            child: ListView.separated(
                                key: ValueKey('${layout.name}-$topic-$query'),
                                padding: const EdgeInsets.only(bottom: 12),
                                itemCount: hits.isEmpty ? 1 : hits.length,
                                separatorBuilder: (_, i) =>
                                    Divider(height: 1, color: p.divider),
                                itemBuilder: (_, i) {
                                  if (hits.isEmpty)
                                    return Padding(
                                        padding: EdgeInsets.all(14),
                                        child: Text(
                                            tr('다른 기능 이름이나 단축키를 검색해 보세요.')));
                                  final hit = hits[i];
                                  final body = Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(hit.label,
                                            style: TextStyle(
                                                fontSize: 14,
                                                color: p.ink,
                                                fontWeight: FontWeight.w700)),
                                        const SizedBox(height: 3),
                                        Text(hit.detail, style: small)
                                      ]);
                                  final keycap = Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                          color: p.keyCap,
                                          border: Border.all(
                                              color: p.divider, width: .8),
                                          borderRadius:
                                              BorderRadius.circular(7)),
                                      child: Text(hit.keys,
                                          style: TextStyle(
                                              color: p.ink,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600)));
                                  return Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12, horizontal: 2),
                                      child: hit.keys.isEmpty
                                          ? body
                                          : tight
                                              ? Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                      keycap,
                                                      const SizedBox(height: 6),
                                                      body
                                                    ])
                                              : Row(children: [
                                                  Expanded(child: body),
                                                  const SizedBox(width: 16),
                                                  ConstrainedBox(
                                                      constraints:
                                                          BoxConstraints(
                                                              maxWidth:
                                                                  c.maxWidth *
                                                                      .42),
                                                      child: keycap)
                                                ]));
                                }))
                      ]));
            })));
  }
}

