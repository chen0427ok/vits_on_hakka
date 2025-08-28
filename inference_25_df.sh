#!/bin/bash

# --- 設定區 ---

# 指定您的 Conda 環境名稱
CONDA_ENV_NAME="vits"

# 指定您要使用的模型 checkpoint (生成器 G)
MODEL_PATH="./Dapu_OUTPUT_MODEL/G_latest.pth"

# 指定與模型配對的設定檔
CONFIG_PATH="./Dapu_OUTPUT_MODEL/config.json"

# 指定文字輸入檔案 (可以放多個檔案)
INPUT_FILES=(
    "/mnt/md0/user_brian0427/VITS-fast-fine-tuning/df_hakka_25_test.txt"
)

# 指定要輪流使用的說話者 Speaker ID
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
OUTPUT_DIR="tts_new_dapu_result_random5"
# 指定最終輸出的 jsonl 檔案名稱
OUTPUT_JSONL_FILE="tts_new_dapu_random5.jsonl"


# --- 腳本主體 ---

# 啟用 Conda 環境
echo "正在啟用 Conda 環境: $CONDA_ENV_NAME"
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate "$CONDA_ENV_NAME"

# 檢查 Conda 環境是否成功啟用
if [ $? -ne 0 ]; then
    echo "錯誤：無法啟用 Conda 環境 '$CONDA_ENV_NAME'。請確認名稱是否正確。"
    exit 1
fi
export CUDA_VISIBLE_DEVICES=0
echo "已設定使用 GPU: 0"

# 建立輸出資料夾，並清空舊檔案以確保配對正確
echo "正在準備輸出目錄..."
rm -rf "$OUTPUT_DIR"
mkdir -p "$OUTPUT_DIR"
# 清空舊的 jsonl 檔案
> "$OUTPUT_JSONL_FILE"
echo "音檔將儲存至: $OUTPUT_DIR/"
echo "資料集紀錄將儲存至: $OUTPUT_JSONL_FILE"


# 初始化計數器
total_audio_count=0 # 全局音檔計數器，用於確保檔名唯一
success_count=0
text_line_count=0 # 用於計數處理了多少行原始文本

# <<<--- 新增：檢查 Speaker 總數是否足夠 ---<<<
NUM_TO_SELECT=5
if [ ${#TARGET_SPEAKERS[@]} -lt $NUM_TO_SELECT ]; then
    echo "錯誤：目標 Speaker 總數 (${#TARGET_SPEAKERS[@]}) 少於要隨機選取的數量 ($NUM_TO_SELECT)。"
    exit 1
fi

# 遍歷所有輸入檔案
for file in "${INPUT_FILES[@]}"; do
    echo "========================================"
    echo ">>> 正在處理檔案: $file"
    echo "========================================"

    # 逐行讀取檔案內容
    while IFS= read -r line || [[ -n "$line" ]]; do
        if [ -z "$line" ]; then
            continue
        fi
        
        echo ""
        echo "--- 正在處理原始文本第 $text_line_count 句 ---"
        echo "  [資訊] 文本: $line"
        
        # <<<--- 核心修改點 1：隨機選取 5 位不重複的 Speaker ---<<<
        # 使用 shuf 命令隨機排序 Speaker 列表，並用 head -n 5 取前五個
        # mapfile (或 readarray) 將 shuf 的輸出讀入一個新的陣列 random_speakers
        echo "  [資訊] 正在從 ${#TARGET_SPEAKERS[@]} 位 Speaker 中隨機選取 $NUM_TO_SELECT 位..."
        mapfile -t random_speakers < <(shuf -e "${TARGET_SPEAKERS[@]}" | head -n $NUM_TO_SELECT)
        
        # <<<--- 核心修改點 2：為每一位隨機選中的 Speaker 執行生成 ---<<<
        for current_speaker in "${random_speakers[@]}"; do
            echo "  ---------------------------------"
            # 使用全局計數器確保檔名唯一
            output_filename=$(printf "%04d-%s.wav" "$total_audio_count" "$current_speaker")

            echo "  [生成] 音檔編號: $total_audio_count, Speaker: '$current_speaker'"
            echo "  [生成] 預計輸出檔名: $output_filename"
        
            # 這部分與您原來的腳本幾乎一樣，只是被包在新的 for 迴圈內
            python cmd_inference.py \
                -m "$MODEL_PATH" \
                -c "$CONFIG_PATH" \
                -o "$OUTPUT_DIR" \
                -on "${output_filename%.wav}" \
                -s "$current_speaker" \
                -t "[ZH]${line}[ZH]" \
                -l "Mix"
            
            if [ $? -eq 0 ]; then
                # 檔案檢查與 jsonl 寫入邏輯不變
                audio_full_path=$(realpath "$OUTPUT_DIR/$output_filename")
                if [ -f "$audio_full_path" ]; then
                    export AUDIO_PATH_VAR="$audio_full_path"
                    export TEXT_VAR="$line"
                    json_entry=$(python -c 'import os, json; print(json.dumps({"audio": os.environ["AUDIO_PATH_VAR"], "text": os.environ["TEXT_VAR"]}, ensure_ascii=False))')
                    
                    echo "$json_entry" >> "$OUTPUT_JSONL_FILE"
                    echo "  [成功] 已將紀錄寫入 $OUTPUT_JSONL_FILE"
                    success_count=$((success_count + 1))
                else
                    echo "  [錯誤] Python 腳本回報成功，但找不到預期的輸出音檔 '$audio_full_path'！"
                fi
            else
                echo "  [錯誤] Python 推論腳本 (cmd_inference.py) 執行失敗！"
            fi

            # 每次生成後，全局音檔計數器加一
            total_audio_count=$((total_audio_count + 1))
        done

        # 處理完一句原始文本後，文本行數計數器加一
        text_line_count=$((text_line_count + 1))
    done < "$file"
done

echo ""
echo "--- 推論與資料集建立完成 ---"
echo "總共處理了 $text_line_count 句原始文本。"
echo "總共嘗試生成了 $total_audio_count 個音檔 (每句 $NUM_TO_SELECT 個)。"
echo "成功生成了 $success_count 個音檔並寫入紀錄。"
echo "所有音檔皆已儲存於 '$OUTPUT_DIR' 資料夾中。"
echo "對應的資料集紀錄已儲存於 '$OUTPUT_JSONL_FILE' 檔案中。"