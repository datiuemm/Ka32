import re
import sys
from pathlib import Path

def fix_addrmap_to_regfile(file_path):
    path = Path(file_path)
    if not path.exists():
        print(f"Error: File '{file_path}' không tồn tại.")
        return

    try:
        content = path.read_text(encoding='utf-8')
        
        count = 0
        def replace_func(match):
            nonlocal count
            count += 1
            # Giữ nguyên addrmap đầu tiên (root), đổi các addrmap lồng bên trong thành regfile
            return "regfile" if count > 1 else match.group(0)

        # Thay thế chính xác từ khóa addrmap (dùng word boundary \b)
        new_content = re.sub(r'\baddrmap\b', replace_func, content)

        path.write_text(new_content, encoding='utf-8')
        print(f"Success: Đã cập nhật hierarchy cho '{file_path}'")
        
    except Exception as e:
        print(f"Error: Không thể xử lý file. Chi tiết: {e}")

if __name__ == "__main__":
    if len(sys.argv) > 1:
        fix_addrmap_to_regfile(sys.argv[1])
    else:
        print("Usage: python script.py <path_to_file.rdl>")
