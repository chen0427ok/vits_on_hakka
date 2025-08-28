#!/bin/bash

# --- 設定區 ---

# 指定您的 Conda 環境名稱
CONDA_ENV_NAME="vits"

# 指定您要使用的模型 checkpoint (生成器 G)
# 預設使用最新訓練好的模型
MODEL_PATH="./OUTPUT_MODEL/G_latest.pth"

# 指定與模型配對的設定檔
# 訓練腳本會將 modified_finetune_speaker.json 複製一份到 OUTPUT_MODEL 並命名為 config.json
CONFIG_PATH="./OUTPUT_MODEL/config.json"

# 指定文字輸入檔案 (可以放多個檔案)
INPUT_FILES=(
    "/mnt/md0/user_brian0427/VITS-fast-fine-tuning/zf_hakka_filter.txt"
)

# 指定要輪流使用的說話者 Speaker ID
# 這些名稱必須與您 modified_finetune_speaker.json 中 "speakers" 的 key 完全一致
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
# 指定輸出音檔的資料夾名稱
OUTPUT_DIR="zf_generate_result"

# --- 腳本主體 ---

# 啟用 Conda 環境
echo "正在啟用 Conda 環境: $CONDA_ENV_NAME"
source $(conda info --base)/etc/profile.d/conda.sh
conda activate $CONDA_ENV_NAME

# 檢查 Conda 環境是否成功啟用
if [ $? -ne 0 ]; then
    echo "錯誤：無法啟用 Conda 環境 '$CONDA_ENV_NAME'。請確認名稱是否正確。"
    exit 1
fi
export CUDA_VISIBLE_DEVICES=0
echo "已設定使用 GPU: 0"
# 建立輸出資料夾
mkdir -p "$OUTPUT_DIR"
echo "音檔將儲存至: $OUTPUT_DIR/"

# 初始化計數器
line_count=0
speaker_count=${#TARGET_SPEAKERS[@]}

# 遍歷所有輸入檔案
for file in "${INPUT_FILES[@]}"; do
    echo "正在處理檔案: $file"
    # 檢查檔案是否存在
    if [ ! -f "$file" ]; then
        echo "警告：找不到檔案 $file，將跳過。"
        continue
    fi

    # 逐行讀取檔案內容
    while IFS= read -r line || [[ -n "$line" ]]; do
        # 跳過空行
        if [ -z "$line" ]; then
            continue
        fi
        
        # 使用取餘數的方式輪流選擇 Speaker
        speaker_index=$((line_count % speaker_count))
        current_speaker=${TARGET_SPEAKERS[$speaker_index]}

        # 組合輸出檔案名稱 (例如: 0001-ZF323S3100.wav)
        output_filename=$(printf "%04d-%s.wav" "$line_count" "$current_speaker")

        echo "正在生成第 $line_count 句: 使用 Speaker '$current_speaker'"
        echo "文本內容: $line"

        # 呼叫 VITS 的 cmd_inference.py 進行推論
        python cmd_inference.py \
            -m "$MODEL_PATH" \
            -c "$CONFIG_PATH" \
            -o "$OUTPUT_DIR" \
            -on "$output_filename" \
            -s "$current_speaker" \
            -t "[ZH]${line}[ZH]" \
            -l "Mix"

        # 更新計數器
        line_count=$((line_count + 1))
    done < "$file"
done

echo ""
echo "--- 推論完成 ---"
echo "總共生成了 $line_count 個音檔。"
echo "所有音檔皆已儲存於 '$OUTPUT_DIR' 資料夾中。"