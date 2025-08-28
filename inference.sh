#!/bin/bash

# --- 設定區 ---

# 指定您的 Conda 環境名稱
CONDA_ENV_NAME="vits"

# 指定您要使用的模型 checkpoint (生成器 G)
# 預設使用最新訓練好的模型
MODEL_PATH="./Dapu_OUTPUT_MODEL/G_latest.pth"

# 指定與模型配對的設定檔
# 訓練腳本會將 modified_finetune_speaker.json 複製一份到 OUTPUT_MODEL 並命名為 config.json
CONFIG_PATH="./Dapu_OUTPUT_MODEL/config.json"

# 指定文字輸入檔案 (可以放多個檔案)
INPUT_FILES=(
    "/mnt/md0/user_brian0427/VITS-fast-fine-tuning/df_hakka_filter.txt"
)

# 指定要輪流使用的說話者 Speaker ID
# 這些名稱必須與您 modified_finetune_speaker.json 中 "speakers" 的 key 完全一致
TARGET_SPEAKERS=(
    'DF101J2003' 'DF101K2001' 'DF101L2003' 'DF102J2002' 'DF102K2002' 'DF102L2002'
    'DF103J2005' 'DF103K2001' 'DF103L2005' 'DF103M2005' 'DF106J2045' 'DF106K2002'
    'DF106L2045' 'DF106M2045' 'DF108J2083' 'DF108K2002' 'DF108L2083' 'DF108M2083'
    'DF110J2043' 'DF110K2002' 'DF110L2043' 'DF110M2043' 'DF111J2019' 'DF111K2001'
    'DF111L2019' 'DF139J2084' 'DF139K2001' 'DF139L2084' 'DF139M2084' 'DF204J2059'
    'DF204K2002' 'DF204L2059' 'DM101J2004' 'DM101K2001' 'DM101L2004' 'DM101M2001'
    'DM101M2004' 'DM101M2008' 'DM102J2025' 'DM102K2002' 'DM102L2025' 'DM102M2025'
    'DM105J2007' 'DM105K2001' 'DM105L2007' 'DM105M2007' 'DM106J2017' 'DM106K2002'
    'DM106L2017' 'DM106M2017' 'DM111J2026' 'DM111K2001' 'DM111L2026' 'DM111M2026'
    'DM115J2077' 'DM115K2001' 'DM115L2077' 'DM115M2077' 'DM201J2048' 'DM201K2001'
    'DM201L2048' 'DM202J2063' 'DM202K2002' 'DM202L2063'
)

# 指定輸出音檔的資料夾名稱
OUTPUT_DIR="df_generate_result"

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