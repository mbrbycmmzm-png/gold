# 영상편집 작업 규칙

도구: ffmpeg(컷·합성·인코딩), Cohere Transcribe 2(받아쓰기), HyperFrames(모션그래픽). 설치는 `./setup.sh`.

## 순서
1. ffmpeg로 컷 편집을 먼저 끝낸다. 받아쓰기는 **컷이 끝난 영상**으로 해야 자막 시각이 맞는다.
2. `.venv/bin/python transcribe.py 컷본.mp4 work/words.json`
3. `python3 subs.py auto work/words.json work/lines.txt`
   Claude Code 안에서 직접 나눌 때는 lines.txt를 쓰고 `subs.py check`가 통과할 때까지 고친다.
4. `python3 subs.py build work/words.json work/lines.txt work/subs`
5. `python3 subs.py burn 컷본.mp4 work/subs.ass 결과.mp4`
6. 자막이 뜨는 시점의 프레임을 뽑아 눈으로 확인한 뒤 보낸다.

## 자막
- 글자수로 나누지 않는다. 의미와 품사로 끊는다. 규칙은 `subs.py`의 `RULES`에 있다.
- 글자수는 눈대중하지 않는다. 항상 `subs.py check`로 잰다.
- 잘못 받아쓴 단어는 lines.txt에서 고친다. 단어 개수는 유지한다(시각이 단어 순서로 붙는다).

## 모션그래픽
- 자막이 이미 글자를 보여준다. 모션그래픽에 같은 문장을 또 쓰지 않는다.
- 그림, 실물 사진, 움직임으로 보여준다. 글자는 숫자나 고유명사처럼 꼭 필요한 것만.
- 새로 만들기 전에 `hyperframes catalog "검색어"`로 있는 블록을 찾는다.
- 렌더 전에 `hyperframes check`를 돌린다.

## 음악
- 스톡 음원을 코드로 비슷하게 다시 만들지 않는다. 멜로디나 샘플이 남으면 2차적 저작물이라 권리 문제가 그대로다.
- 분위기·BPM·악기만 참고해 새로 만들거나, YouTube 오디오 보관함 음원을 쓴다.
