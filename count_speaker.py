import json
from collections import Counter
import os

def analyze_manifest(file_path):
    """
    分析 manifest 檔案，統計每個 speaker 的行數，並印出前三名。

    Args:
        file_path (str): manifest 檔案的絕對路徑。
    """
    # 檢查檔案是否存在
    if not os.path.exists(file_path):
        print(f"錯誤：在指定路徑找不到檔案 '{file_path}'")
        print("請確認檔案路徑是否正確，以及程式是否有權限讀取該檔案。")
        return

    # 使用 Counter 來統計每個 speaker 的行數
    speaker_counts = Counter()

    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            for line in f:
                try:
                    # 解析 JSON 行
                    manifest_entry = json.loads(line.strip())
                    audio_path = manifest_entry.get("audio", "")
                    
                    # 從路徑中提取 speaker ID
                    # 假設 speaker ID 是倒數第二個部分 (例如 .../speaker_id/file.wav)
                    path_parts = audio_path.split('/')
                    if len(path_parts) >= 2:
                        speaker_id = path_parts[-2]
                        speaker_counts[speaker_id] += 1
                except (json.JSONDecodeError, IndexError) as e:
                    print(f"警告：跳過格式錯誤的一行：{line.strip()} - 錯誤：{e}")

        # 找出數量最多的前三名 speaker
        top_three_speakers = speaker_counts.most_common(3)

        # 檢查是否有任何資料被處理
        if not top_three_speakers:
            print("檔案中沒有可分析的資料，或資料格式不符預期。")
            return

        # 在 terminal 上印出結果
        print(f"成功分析檔案：{file_path}")
        print("佔據行數前三名的 Speaker ID 分別是：")
        for speaker, count in top_three_speakers:
            print(f"Speaker ID: {speaker}, 行數: {count}")

    except Exception as e:
        print(f"處理檔案時發生錯誤：{e}")

if __name__ == "__main__":
    # 使用您指定的檔案路徑
    manifest_file = '/mnt/md0/user_brian0427/VITS-fast-fine-tuning/train_all_manifest.jsonl'
    analyze_manifest(manifest_file)