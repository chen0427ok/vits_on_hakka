# import os
# import json

# def extract_and_format_speakers(file_path):
#     """
#     從 .jsonl 檔案中提取唯一的說話者ID，並將其分類格式化為 shell 陣列。

#     Args:
#         file_path (str): 輸入的 .jsonl 檔案路徑。
#     """
#     unique_speaker_ids = set()

#     print(f"正在讀取並解析檔案: {file_path}")
#     try:
#         with open(file_path, 'r', encoding='utf-8') as f:
#             for line in f:
#                 try:
#                     # 讀取單行 JSON 資料
#                     data = json.loads(line)
#                     audio_path = data.get("audio")

#                     if audio_path:
#                         # 提取音檔所在資料夾的名稱作為 speaker_id
#                         # 例如: /path/to/DF108K2002/file.wav -> DF108K2002
#                         speaker_id = os.path.basename(os.path.dirname(audio_path))
#                         unique_speaker_ids.add(speaker_id)
#                 except json.JSONDecodeError:
#                     print(f"警告：跳過無法解析的行: {line.strip()}")
#                     continue

#     except FileNotFoundError:
#         print(f"錯誤：找不到檔案 '{file_path}'。請確認路徑是否正確。")
#         return
#     except Exception as e:
#         print(f"處理檔案時發生錯誤: {e}")
#         return

#     if not unique_speaker_ids:
#         print("未在檔案中找到任何有效的 speaker ID。")
#         return

#     print(f"處理完成，共找到 {len(unique_speaker_ids)} 個不重複的 Speaker ID。")

#     # --- 分類 Speaker IDs ---
#     d_speakers = sorted([sid for sid in unique_speaker_ids if sid.startswith('D')])
#     z_speakers = sorted([sid for sid in unique_speaker_ids if sid.startswith('Z')])
    
#     # --- 格式化輸出 ---
#     def format_as_shell_array(variable_name, id_list, speakers_per_line=6):
#         """將 ID 列表格式化為美觀的 shell 陣列字串。"""
#         if not id_list:
#             return f"{variable_name}=()"
        
#         output = f"{variable_name}=(\n"
        
#         # 將 ID 列表分行處理
#         for i in range(0, len(id_list), speakers_per_line):
#             # 取得目前這一行的 speakers
#             line_chunk = id_list[i:i + speakers_per_line]
#             # 將每個 ID 加上單引號
#             quoted_chunk = [f"'{sid}'" for sid in line_chunk]
#             # 用空格連接，並在行首加上縮排
#             output += "    " + ' '.join(quoted_chunk) + "\n"
            
#         output += ")"
#         return output

#     print("\n" + "="*50)
#     print("格式化輸出結果：")
#     print("="*50 + "\n")
    
#     print(format_as_shell_array("D_TARGET_SPEAKERS", d_speakers))
#     print("\n") # 增加間隔
#     print(format_as_shell_array("Z_TARGET_SPEAKERS", z_speakers))


# if __name__ == "__main__":
#     # --- 請在此處設定您的輸入檔案路徑 ---
#     jsonl_input_file = "/mnt/md0/user_brian0427/VITS-fast-fine-tuning/train_all_manifest_Corpus.jsonl"
    
#     extract_and_format_speakers(jsonl_input_file)


