#!/bin/bash
set -euo pipefail

# --- 設定區 ---

# Conda 環境
CONDA_ENV_NAME="vits"

# 模型與設定
MODEL_PATH="./OUTPUT_MODEL/G_latest.pth"
CONFIG_PATH="./OUTPUT_MODEL/config.json"

# 文字輸入檔案（可多個）
INPUT_FILES=(
  "/mnt/md0/user_brian0427/VITS-fast-fine-tuning/zf_hakka_25_test.txt"
)

# 目標說話者（需與 config.json / modified_finetune_speaker.json 的 speakers 對齊）
TARGET_SPEAKERS=(
    'ZF101P2007' 'ZF101Q2001' 'ZF101R2007' 'ZF101S2007' 'ZF102P2001' 'ZF102Q2002'
    'ZF102R2001' 'ZF102S2001' 'ZF103P2005' 'ZF103Q2001' 'ZF103R2005' 'ZF103S2005'
    'ZF105P2009' 'ZF105Q2001' 'ZF105R2009' 'ZF105S2009' 'ZF113P2101' 'ZF113Q2003'
    'ZF113R2042' 'ZF301P2008' 'ZF301Q2001' 'ZF301R2008' 'ZF301S2008' 'ZF302P2002'
    'ZF302Q2002' 'ZF302R2002' 'ZF302S2002' 'ZF317P2101' 'ZF317S3101' 'ZF317S3102'
    'ZF317S3103' 'ZF319P2101' 'ZF319S3101' 'ZF319S3102' 'ZF319S3103' 'ZF321P2101'
    'ZF321S3100' 'ZF323P2101' 'ZF323S3100' 'ZM113P2101' 'ZM113Q2003' 'ZM113R2016'
    'ZM113R2101' 'ZM113S2016' 'ZM113S2101' 'ZM115P2101' 'ZM115Q2003' 'ZM115R2038'
    'ZM115S2038' 'ZM118P2102' 'ZM118Q2004' 'ZM118R2050' 'ZM119P2101' 'ZM119Q2003'
    'ZM119R2051' 'ZM119S2051' 'ZM201P2003' 'ZM201Q2001' 'ZM201R2003'
)

# 輸出資料夾
OUTPUT_DIR="zf25_generate_result"

# --- 主程式 ---

echo "啟用 Conda 環境: $CONDA_ENV_NAME"
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate "$CONDA_ENV_NAME" || { echo "無法啟用環境 $CONDA_ENV_NAME"; exit 1; }

export CUDA_VISIBLE_DEVICES=0
echo "已設定使用 GPU: $CUDA_VISIBLE_DEVICES"

mkdir -p "$OUTPUT_DIR"
echo "音檔將儲存至: $OUTPUT_DIR/"

# 檢查輸入檔是否存在
for file in "${INPUT_FILES[@]}"; do
  if [[ ! -f "$file" ]]; then
    echo "警告：找不到檔案 $file，將跳過。"
  fi
done

total_generated=0

# 外層：每個 Speaker 都要唸全部句子
for current_speaker in "${TARGET_SPEAKERS[@]}"; do
  echo ""
  echo "====== 開始生成 Speaker: $current_speaker ======"

  # 給這個 speaker 單獨的流水號（檔名內含 speaker，重設也不會撞名）
  line_idx_for_speaker=0

  for file in "${INPUT_FILES[@]}"; do
    [[ -f "$file" ]] || continue

    echo "處理檔案: $file"

    # 逐行讀取
    while IFS= read -r line || [[ -n "${line:-}" ]]; do
      # 跳過空行（純空白也略過）
      if [[ -z "${line//[$' \t\r\n']}" ]]; then
        continue
      fi

      # 組檔名：Speaker-000001.wav（不會與其他 speaker 撞名）
      output_filename=$(printf "%s-%06d" "$current_speaker" "$line_idx_for_speaker")

      echo "[$current_speaker] 第 $(printf "%d" $((line_idx_for_speaker+1))) 句"
      echo "文本: $line"
      echo "輸出: $OUTPUT_DIR/$output_filename"

      python cmd_inference.py \
        -m "$MODEL_PATH" \
        -c "$CONFIG_PATH" \
        -o "$OUTPUT_DIR" \
        -on "$output_filename" \
        -s "$current_speaker" \
        -t "[ZH]${line}[ZH]" \
        -l "Mix"

      line_idx_for_speaker=$((line_idx_for_speaker + 1))
      total_generated=$((total_generated + 1))
    done < "$file"
  done

  echo "====== 結束 Speaker: $current_speaker，共生成 $line_idx_for_speaker 段 ======"
done

echo ""
echo "--- 全部推論完成 ---"
echo "總共生成了 $total_generated 個音檔。"
echo "輸出資料夾：$OUTPUT_DIR"
