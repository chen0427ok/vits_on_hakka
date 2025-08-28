import json
import os

# --- 設定 ---
# 輸入的 jsonl 檔案名稱
input_jsonl_file = "train_all_manifest_Corpus.jsonl"

# 最終輸出的檔案名稱
output_txt_file = "short_character_anno.txt"
# --- 結束設定 ---

print(f"開始處理檔案: {input_jsonl_file}")
print(f"目標說話者: 所有 ZF 和 ZM 開頭的 ID")

# 處理後的資料將存放在這裡
output_lines = []
processed_count = 0
skipped_count = 0

try:
    with open(input_jsonl_file, 'r', encoding='utf-8') as f_in:
        # 逐行讀取 jsonl 檔案
        for line in f_in:
            data = json.loads(line)
            audio_path = data["audio"]
            text = data["text"]
            
            # 從檔案路徑中提取說話者 ID
            try:
                # 假設路徑格式為 /.../speaker_id/filename.wav
                head, tail = os.path.split(audio_path)
                speaker_id = os.path.basename(head)
            except Exception:
                # 如果路徑解析失敗，跳過此行
                skipped_count += 1
                continue
            
            # <<<--- 修改部分：檢查 speaker_id 是否以 "ZF" 或 "ZM" 開頭 ---<<<
            if speaker_id.startswith("DF") or speaker_id.startswith("DM"):
                # 如果是，則保留這筆資料
                formatted_line = f"{audio_path}|{speaker_id}|[ZH]{text}[ZH]\n"
                output_lines.append(formatted_line)
                processed_count += 1
            else:
                # 如果不是，則忽略
                skipped_count += 1

    # 將所有處理好的行寫入到新的 txt 檔案中
    with open(output_txt_file, 'w', encoding='utf-8') as f_out:
        f_out.writelines(output_lines)
        
    print("-" * 30)
    print("處理完成！")
    print(f"總共保留了 {processed_count} 筆資料。")
    print(f"總共跳過了 {skipped_count} 筆不符資格的資料。")
    print(f"已成功生成檔案: {output_txt_file}")
    print("-" * 30)

except FileNotFoundError:
    print(f"錯誤：找不到輸入檔案 '{input_jsonl_file}'。請確認檔案名稱是否正確，且與此程式碼放在同一個資料夾中。")
except Exception as e:
    print(f"處理過程中發生錯誤: {e}")