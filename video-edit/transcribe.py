#!/usr/bin/env python3
"""영상/음성 -> words.json (단어별 시작·끝 시각). Cohere Transcribe 2를 로컬에서 돌린다.

사용법: .venv/bin/python transcribe.py 영상.mp4 work/words.json [--nano] [--clean] [--lang ko]
"""
import argparse, json, os, subprocess, sys, tempfile
from pathlib import Path


def main():
    p = argparse.ArgumentParser()
    p.add_argument("media")
    p.add_argument("out")
    p.add_argument("--lang", default="ko")
    p.add_argument("--nano", action="store_true", help="작고 빠른 450M 모델")
    p.add_argument("--clean", action="store_true", help="'어', '음' 같은 군말 빼기")
    a = p.parse_args()

    os.environ.setdefault("HF_HUB_DISABLE_XET", "1")  # 클라우드 환경에서 xet 서버가 막혀 다운로드가 멈추는 것 방지
    import torch
    from transformers import AutoModelForSpeechSeq2Seq, AutoProcessor

    model_id = "CohereLabs/cohere-transcribe-2.0" + ("-nano" if a.nano else "")
    with tempfile.TemporaryDirectory() as tmp:
        wav = str(Path(tmp) / "a.wav")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", a.media, "-vn", "-ac", "1", "-ar", "16000", wav], check=True)
        processor = AutoProcessor.from_pretrained(model_id)
        model = AutoModelForSpeechSeq2Seq.from_pretrained(
            model_id, device_map="cuda" if torch.cuda.is_available() else "cpu")
        inputs = processor.apply_transcription_request(
            wav, language=a.lang, transcript_mode="clean" if a.clean else "verbatim",
        ).to(model.device, dtype=model.dtype)
        with torch.inference_mode():
            outputs = model.generate(**inputs, return_alignment_logits=True)
        chunk_index = inputs.get("audio_chunk_index")
        texts = processor.decode(outputs.sequences, skip_special_tokens=True, audio_chunk_index=chunk_index)
        result = processor.align_word_timestamps(
            texts, outputs.alignment_logits, inputs["attention_mask"],
            language=a.lang, audio_chunk_index=chunk_index)[0]

    if result.get("unaligned_words"):
        print("경고: 시각을 못 맞춰 빠진 단어:", result["unaligned_words"], result.get("alignment_error"), file=sys.stderr)
    words = [{"text": c["text"], "start": round(c["timestamp"][0], 3), "end": round(c["timestamp"][1], 3)}
             for c in result["chunks"]]
    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    Path(a.out).write_text(json.dumps(words, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{len(words)}단어 -> {a.out}\n{texts[0]}")


if __name__ == "__main__":
    main()
