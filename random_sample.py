import json
import random

def sample_jsonl_in_chunks(input_file, output_file, chunk_size=5):
    """
    從一個 JSON Lines 檔案中，以固定大小的區塊進行隨機取樣。

    Args:
        input_file (str): 輸入的 .jsonl 檔案路徑。
        output_file (str): 輸出的 .jsonl 檔案路徑。
        chunk_size (int): 每個區塊的大小（例如 5）。
    """
    print(f"開始處理檔案：{input_file}")
    
    try:
        with open(input_file, 'r', encoding='utf-8') as f_in, \
             open(output_file, 'w', encoding='utf-8') as f_out:
            
            chunk = []
            lines_processed = 0
            lines_written = 0

            for line in f_in:
                # 將當前行加入區塊中 (移除可能的前後空白)
                line = line.strip()
                if not line:  # 跳過空行
                    continue
                
                chunk.append(line)
                lines_processed += 1
                
                # 當區塊滿了，就進行處理
                if len(chunk) == chunk_size:
                    # 從區塊中隨機選取一行
                    selected_line = random.choice(chunk)
                    
                    # 將選中的行寫入新檔案，並加上換行符
                    f_out.write(selected_line + '\n')
                    lines_written += 1
                    
                    # 清空區塊，準備下一組
                    chunk = []
            
            print("---")
            print(f"處理完成！")
            print(f"總共讀取行數: {lines_processed}")
            print(f"總共寫入行數: {lines_written} (應為讀取行數的 1/{chunk_size})")
            print(f"結果已儲存至：{output_file}")

    except FileNotFoundError:
        print(f"錯誤：找不到輸入檔案 {input_file}")
    except Exception as e:
        print(f"處理過程中發生錯誤：{e}")


# --- 主要執行區塊 ---
if __name__ == "__main__":
    # 設定輸入和輸出檔案的路徑
    input_path = "/mnt/md0/user_brian0427/VITS-fast-fine-tuning/tts_new_zf_random5.jsonl"
    output_path = "tts_new_zf_random_sample_1.jsonl" # 輸出在當前目錄下

    # 執行取樣函式
    sample_jsonl_in_chunks(input_path, output_path, chunk_size=5)