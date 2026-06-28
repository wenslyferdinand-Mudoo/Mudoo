import os
import json
import shutil

REPO_PATH = r"C:\Users\Wensly Ferdinand\Documents\mudoo\Anthropic-Cybersecurity-Skills"
OUTPUT_PATH = r"C:\Users\Wensly Ferdinand\Documents\mudoo\.windsurf\skills\cyber-security"
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))

with open(os.path.join(SCRIPT_DIR, "config.json"), "r", encoding="utf-8") as f:
    config = json.load(f)

exclude_folder = set(config.get("exclude_folder_keywords", []))
bonus_folder = set(config.get("bonus_folder_keywords", []))
include_kw = config.get("include_keywords", [])
exclude_kw = config.get("exclude_keywords", [])
min_score = config.get("min_score", 12)
content_weight = config.get("content_weight", 5)
exclude_weight = config.get("exclude_weight", 15)
folder_bonus = config.get("folder_bonus", 15)


def score(text: str, folder_name: str):
    text = text.lower()
    folder_lower = folder_name.lower()
    s = 0

    for k in bonus_folder:
        if k in folder_lower:
            s += folder_bonus

    for k in include_kw:
        if k in text:
            s += content_weight

    for k in exclude_kw:
        if k in text:
            s -= exclude_weight

    return s


def should_exclude_folder(folder_name: str):
    folder_lower = folder_name.lower()
    for k in exclude_folder:
        if k in folder_lower:
            return True
    return False


def main():
    kept = 0
    skipped = 0
    os.makedirs(OUTPUT_PATH, exist_ok=True)

    for root, dirs, files in os.walk(REPO_PATH):
        for file in files:
            if file != "SKILL.md":
                continue
            path = os.path.join(root, file)
            folder_name = os.path.basename(root)

            if should_exclude_folder(folder_name):
                skipped += 1
                continue

            with open(path, "r", encoding="utf-8", errors="ignore") as f:
                content = f.read()

            s = score(content, folder_name)

            if s >= min_score:
                target_dir = os.path.join(OUTPUT_PATH, folder_name)
                os.makedirs(target_dir, exist_ok=True)
                shutil.copy2(path, os.path.join(target_dir, "SKILL.md"))
                print(f"[KEPT] {folder_name} | score={s}")
                kept += 1

    print(f"\nTOTAL KEPT: {kept} | SKIPPED: {skipped}")


if __name__ == "__main__":
    main()
