import os
import json

# --- 設定 ---

# 包含客語漢字的輸入文字檔案列表
# 程式會按照這個列表的順序讀取檔案
TEXT_FILES = [
    "/mnt/md0/user_brian0427/VITS-fast-fine-tuning/zf_hakka_filter.txt"
]

# TTS 生成的音檔所在的資料夾
AUDIO_DIR = "/mnt/md0/user_brian0427/VITS-fast-fine-tuning/zf_generate_result"

# 最終輸出的 jsonl 檔案路徑
OUTPUT_JSONL_FILE = "/mnt/md0/user_brian0427/VITS-fast-fine-tuning/zf_tts_dataset.jsonl"

# --- 腳本主體 ---

def create_tts_dataset():
    """
    讀取文本檔案和生成的音檔，並將它們配對成 jsonl 格式。
    """
    print("--- 開始生成 TTS 資料集 ---")
    
    # 步驟 1: 讀取所有客語漢字句子到一個列表中
    all_text_lines = []
    print("正在讀取文本檔案...")
    for file_path in TEXT_FILES:
        try:
            with open(file_path, 'r', encoding='utf-8') as f:
                # 讀取每一行，並去除頭尾的空白
                lines = [line.strip() for line in f if line.strip()]
                all_text_lines.extend(lines)
        except FileNotFoundError:
            print(f"警告：找不到檔案 {file_path}，將跳過。")
            continue
    
    if not all_text_lines:
        print("錯誤：未讀取到任何文本內容，程式終止。")
        return

    print(f"成功讀取 {len(all_text_lines)} 句文本。")

    # 步驟 2: 獲取並排序所有生成的音檔
    print(f"正在掃描音檔目錄: {AUDIO_DIR}")
    try:
        # 獲取所有 .wav 檔案並自然排序 (0000, 0001, 0002...)
        wav_files = sorted([f for f in os.listdir(AUDIO_DIR) if f.endswith('.wav')])
    except FileNotFoundError:
        print(f"錯誤：找不到音檔目錄 '{AUDIO_DIR}'。請確認路徑是否正確。")
        return

    if not wav_files:
        print("錯誤：音檔目錄中沒有找到任何 .wav 檔案，程式終止。")
        return
        
    print(f"成功找到 {len(wav_files)} 個音檔。")

    # 步驟 3: 檢查數量是否匹配
    if len(all_text_lines) != len(wav_files):
        print("\n警告：文本總句數與音檔總數不匹配！")
        print(f"  - 文本句數: {len(all_text_lines)}")
        print(f"  - 音檔數量: {len(wav_files)}")
        print("將只處理數量較少的部分，請檢查您的輸入檔案。")
        # 取兩者中較小的數量，以避免索引錯誤
        num_to_process = min(len(all_text_lines), len(wav_files))
    else:
        num_to_process = len(all_text_lines)

    # 步驟 4: 生成 jsonl 檔案
    print(f"正在寫入檔案: {OUTPUT_JSONL_FILE}")
    count = 0
    try:
        with open(OUTPUT_JSONL_FILE, 'w', encoding='utf-8') as f_out:
            for i in range(num_to_process):
                audio_filename = wav_files[i]
                text_line = all_text_lines[i]
                
                # 組合音檔的絕對路徑
                audio_path = os.path.join(AUDIO_DIR, audio_filename)
                
                # 建立字典
                data_entry = {
                    "audio": audio_path,
                    "text": text_line
                }
                
                # 將字典轉換為 JSON 字串並寫入檔案，後面加上換行符
                f_out.write(json.dumps(data_entry, ensure_ascii=False) + '\n')
                count += 1
    except Exception as e:
        print(f"寫入檔案時發生錯誤: {e}")
        return

    print("-" * 30)
    print("處理完成！")
    print(f"總共成功寫入了 {count} 筆資料到 {OUTPUT_JSONL_FILE}")
    print("-" * 30)

if __name__ == "__main__":
    create_tts_dataset()