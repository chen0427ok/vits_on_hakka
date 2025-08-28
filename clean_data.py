#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
TTS 音檔過濾與驗證腳本：
1. 讀取一個包含 TTS 音訊路徑和其原始文本 (Ground Truth) 的 JSONL manifest 檔案。
2. 使用一個已訓練好的 ASR 模型對音訊進行轉錄 (生成偽標籤)。
3. 計算兩個關鍵指標：
    a. 模型對其轉錄結果的信心分數 (avg_logprob)。
    b. 轉錄結果與原始文本之間的字元錯誤率 (CER)。
4. 根據您設定的信心分數和 CER 門檻，過濾出高品質的 (音檔, 文本) 配對。
5. 將過濾後的結果儲存為可用於再訓練的新 JSONL manifest 檔案。
"""
import os
import json
import torch
import pandas as pd
from tqdm import tqdm
from datasets import Audio
from transformers import WhisperForConditionalGeneration, WhisperFeatureExtractor, WhisperTokenizer
from jiwer import cer # <<< 新增：匯入 CER 計算工具

# ====================================================================
#  停用 torchcodec (避免某些環境下的相容性問題)
# ====================================================================
os.environ["HF_DATASETS_DISABLE_TORCHCODEC"] = "1"

# ====================================================================
#                     1. 路徑與參數設定
# ====================================================================

# --- 輸入設定 ---
# 【修改】指定您要用來進行驗證的 ASR 模型
MODEL_CHECKPOINT_PATH = "/mnt/md0/user_brian0427/Fine-Tuning-Whisper-on-LibriSpeech/hakka_2025_epoch_10_model_large_v3_aug_double/best_model"

# 【修改】指定包含 TTS 音檔路徑和原始文本的 JSONL 檔案
TTS_MANIFEST_FILE = "/mnt/md0/user_brian0427/Fine-Tuning-Whisper-on-LibriSpeech/only_tts.jsonl" # 假設這是您的 TTS manifest

# --- 輸出設定 ---
# 輸出結果的目錄
OUTPUT_DIR = "tts_filtering_results/"
# 檔名 1: 包含所有分析結果的 TSV 檔案
TSV_OUTPUT_FILE = os.path.join(OUTPUT_DIR, "tts_filtering_analysis.tsv")
# 檔名 2: 過濾後的高品質資料，用於再訓練
JSONL_OUTPUT_FILE = os.path.join(OUTPUT_DIR, "filtered_tts_manifest.jsonl")

# --- 過濾設定 ---
# 門檻 1: 信心門檻值 (avg_logprob)，數值越大 (越接近0) 代表信心越高
CONFIDENCE_THRESHOLD = -0.3
# 門檻 2: 字元錯誤率門檻值 (CER)，數值越小代表差異越小，品質越高
CER_THRESHOLD = 0.1 # 例如，只接受錯誤率低於 10% 的資料

# --- 腳本設定 ---
os.makedirs(OUTPUT_DIR, exist_ok=True)
TOKENIZER_BASE_MODEL = "openai/whisper-large-v3"


# ====================================================================
#                  2. 載入模型與資料
# ====================================================================

print("正在載入模型、tokenizer 和 feature extractor...")
device = torch.device("cuda:0" if torch.cuda.is_available() else "cpu")
print(f"使用裝置: {device}")

try:
    model = WhisperForConditionalGeneration.from_pretrained(MODEL_CHECKPOINT_PATH).to(device).eval()
    feature_extractor = WhisperFeatureExtractor.from_pretrained(TOKENIZER_BASE_MODEL)
    tokenizer = WhisperTokenizer.from_pretrained(TOKENIZER_BASE_MODEL, language="zh")
except Exception as e:
    print(f"錯誤：無法載入模型或 tokenizer。錯誤訊息: {e}")
    exit()

print(f"正在從 '{TTS_MANIFEST_FILE}' 讀取 TTS 資料...")
try:
    with open(TTS_MANIFEST_FILE, 'r', encoding='utf-8') as f:
        # 將 JSONL 檔案讀取為一個字典列表
        tts_data = [json.loads(line) for line in f if line.strip()]
    print(f"找到 {len(tts_data)} 筆待處理的 TTS 音檔。")
except FileNotFoundError:
    print(f"錯誤：找不到 TTS manifest 檔案 '{TTS_MANIFEST_FILE}'")
    exit()
except json.JSONDecodeError:
    print(f"錯誤：檔案 '{TTS_MANIFEST_FILE}' 格式不正確，無法解析為 JSONL。")
    exit()

# ====================================================================
#                 3. 執行推論並計算指標
# ====================================================================

print("\n=== 開始驗證 TTS 音檔品質 ===")
results = []
audio_loader = Audio(sampling_rate=16_000)

for item in tqdm(tts_data, desc="處理進度"):
    audio_path = item.get("audio")
    ground_truth_text = item.get("text")

    if not audio_path or not ground_truth_text:
        print(f"\n警告：跳過一筆不完整的資料: {item}")
        continue

    try:
        audio_array = audio_loader.decode_example(audio_loader.encode_example(audio_path))['array']
        inputs = feature_extractor(audio_array, sampling_rate=16_000, return_tensors="pt").to(device)

        with torch.no_grad():
            generated_ids = model.generate(
                inputs["input_features"],
                return_dict_in_generate=True,
                output_scores=True,
                max_length=256
            )

        # ASR 模型的辨識結果 (偽標籤)
        pseudo_label = tokenizer.batch_decode(generated_ids.sequences, skip_special_tokens=True)[0].strip()

        # 計算 avg_logprob
        scores = generated_ids.scores
        sequence_logprobs = model.compute_transition_scores(generated_ids.sequences, scores, normalize_logits=True)
        avg_logprob = sequence_logprobs.sum().item() / (generated_ids.sequences.shape[1] - 1)

        # <<< 新增：計算 CER >>>
        # 比較 "原始文本" 和 "辨識結果"
        cer_score = cer(ground_truth_text, pseudo_label)

        if pseudo_label:
            results.append({
                "audio_path": audio_path,
                "ground_truth_text": ground_truth_text,
                "pseudo_label": pseudo_label,
                "avg_logprob": avg_logprob,
                "cer": cer_score
            })

    except Exception as e:
        print(f"\n警告：處理檔案 '{audio_path}' 時發生錯誤，已跳過。錯誤: {e}")

print("=== 驗證完成 ===")


# ====================================================================
#             4. 儲存、過濾與格式化結果
# ====================================================================

if not results:
    print("沒有生成任何有效的結果，程式結束。")
    exit()

# --- 4.1 將所有分析結果寫入 TSV 檔案 ---
print(f"\n正在將所有 {len(results)} 筆分析結果寫入 TSV 檔案...")
df = pd.DataFrame(results)
# 依 CER 和信心度排序，方便查看
df.sort_values(by=['cer', 'avg_logprob'], ascending=[True, False], inplace=True)
df.to_csv(TSV_OUTPUT_FILE, sep='\t', index=False, encoding='utf-8')
print(f"所有分析結果已儲存至: {TSV_OUTPUT_FILE}")

# --- 4.2 根據雙重門檻過濾並寫入 JSONL 檔案 ---
print(f"\n正在根據門檻值 (avg_logprob > {CONFIDENCE_THRESHOLD} AND cer <= {CER_THRESHOLD}) 過濾高品質資料...")
filtered_df = df[
    (df['avg_logprob'] > CONFIDENCE_THRESHOLD) & 
    (df['cer'] <= CER_THRESHOLD)
].copy()
print(f"過濾後剩下 {len(filtered_df)} 筆高品質資料。")

# 準備寫入最終的 manifest 檔案
# 我們要用的是原始的文本，不是偽標籤
final_records = []
for record in filtered_df.to_dict('records'):
    final_records.append({
        'audio': record['audio_path'],
        'text': record['ground_truth_text'] # <<< 使用原始文本
    })

with open(JSONL_OUTPUT_FILE, 'w', encoding='utf-8') as f:
    for record in final_records:
        f.write(json.dumps(record, ensure_ascii=False) + '\n')

print(f"高品質 TTS manifest 已儲存至: {JSONL_OUTPUT_FILE}")
print("\n所有處理完成！")
