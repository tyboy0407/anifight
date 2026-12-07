# -*- coding: utf-8 -*-
"""電腦對手的模擬訓練:同時開好幾個 Godot 程序讓電腦互打,把學到的結果合併,寫成 scripts/cpu_trained.gd。

用法(在專案資料夾執行):
    python tools/train_cpu.py --godot <Godot 的 console 執行檔> [--rounds 6] [--workers 12] [--matches 40]

每一輪:每個工人打 --matches 場(隨機挑角色互打),打完把各自學到的表依「看過幾次」加權平均,
存進 tools/cpu_train_state.json(下一輪、下一次訓練從這裡接著學),並寫出遊戲實際讀的 scripts/cpu_trained.gd。
改了角色的招式或電腦的打法之後重跑一次就好;想從頭學就先刪掉 tools/cpu_train_state.json。

    --versus <舊版控制器.gd>   不訓練,改成讓現在的電腦和另一支控制器比賽,印出勝負(用來確認有沒有變強)。
    --versus untrained         讓「用訓練出來的表」的電腦和「不用表」的電腦比賽(確認訓練有沒有用)。
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STATE = os.path.join(ROOT, "tools", "cpu_train_state.json")
OUTPUT = os.path.join(ROOT, "scripts", "cpu_trained.gd")
INTENTS = 7
CONTEXTS = 29
CELLS = INTENTS * CONTEXTS
SEEN_CAP = 400.0
SMOOTH = 14.0   # 同一種距離的幾個局面互相借資料:看過的次數少於這個數的格子主要看整組的平均


def run_workers(godot, workers, matches, state_in, out_dir, seed, versus):
    processes = []
    for worker in range(workers):
        out = os.path.join(out_dir, "worker_%d.json" % worker)
        log = open(os.path.join(out_dir, "worker_%d.log" % worker), "w", encoding="utf-8")
        command = [godot, "--headless", "--fixed-fps", "60", "--path", ROOT, "-s", "tools/train_cpu.gd", "--",
                   str(worker), str(matches), state_in, out, str(seed)]
        if versus:
            command.append(versus)
        processes.append((subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT), log, out))
    results = []
    for process, log, out in processes:
        process.wait()
        log.close()
        results.append(out)
    return results


def merge(state, outputs):
    """把這一輪每個工人的表併進 state(依這一輪新看過的次數加權)。回傳這一輪一共多了幾筆。"""
    added = 0.0
    tables = []
    for path in outputs:
        if os.path.exists(path):
            with open(path, encoding="utf-8") as handle:
                tables.append(json.load(handle))
    keys = set()
    for table in tables:
        keys.update(table.keys())
    for key in sorted(keys):
        entry = state.setdefault(key, {"mean": [0.0] * CELLS, "seen": [0.0] * CELLS})
        for cell in range(CELLS):
            weight = 0.0
            total = 0.0
            for table in tables:
                if key in table:
                    count = float(table[key]["seen"][cell])
                    weight += count
                    total += count * float(table[key]["mean"][cell])
            if weight > 0.0:
                entry["mean"][cell] = total / weight
                entry["seen"][cell] = min(float(entry["seen"][cell]) + weight, SEEN_CAP)
                added += weight
    return added


def smoothed(entry):
    """遊戲用的表:看過很少次的格子往同一組(同一種距離)的平均靠。"""
    mean = entry["mean"]
    seen = entry["seen"]
    values = [0.0] * CELLS
    for intent in range(INTENTS):
        for group in range(5):
            contexts = list(range(group * 9, group * 9 + 9)) if group < 3 else [24 + group]
            weight = sum(seen[c * INTENTS + intent] for c in contexts)
            parent = sum(seen[c * INTENTS + intent] * mean[c * INTENTS + intent] for c in contexts) / weight if weight > 0 else 0.0
            for c in contexts:
                cell = c * INTENTS + intent
                n = seen[cell]
                if len(contexts) == 1:
                    values[cell] = mean[cell] * n / (n + 6.0)
                else:
                    values[cell] = (n * mean[cell] + SMOOTH * parent) / (n + SMOOTH)
    return values


def write_table(state, path):
    lines = [
        "class_name CpuTrained",
        "extends RefCounted",
        "## 模擬對戰訓練出來的戰術表(tools/train_cpu.py 產生,不要手改)。",
        "## 每個角色一列:29 種局面 × 7 種打法,數字是「這種局面用這種打法,平均多打掉對手幾百點血」(負的是吃虧)。",
        "## 局面與打法的順序見 CpuBrain。",
        "",
        "const TABLE: Dictionary = {",
    ]
    for key in sorted(state.keys()):
        values = ", ".join("%.3f" % value for value in smoothed(state[key]))
        lines.append('\t"%s": [%s],' % (key, values))
    lines.append("}")
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(lines) + "\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", required=True)
    parser.add_argument("--rounds", type=int, default=6)
    parser.add_argument("--workers", type=int, default=12)
    parser.add_argument("--matches", type=int, default=40)
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--versus", default="")
    args = parser.parse_args()

    if args.versus:
        with tempfile.TemporaryDirectory() as folder:
            run_workers(args.godot, args.workers, args.matches, "-", folder, args.seed, args.versus if args.versus == "untrained" else os.path.abspath(args.versus))
            totals = [0, 0, 0]
            for worker in range(args.workers):
                with open(os.path.join(folder, "worker_%d.log" % worker), encoding="utf-8", errors="replace") as handle:
                    for line in handle:
                        if line.startswith("VERSUS"):
                            for index, part in enumerate(line.split()[1:4]):
                                totals[index] += int(part.split("=")[1])
                        elif "SCRIPT ERROR" in line:
                            print(line.rstrip())
            played = sum(totals)
            print("new %d  old %d  draw %d  (new wins %.0f%%)" % (totals[0], totals[1], totals[2], 100.0 * totals[0] / max(played, 1)))
        return

    state = {}
    if os.path.exists(STATE):
        with open(STATE, encoding="utf-8") as handle:
            state = json.load(handle)
    for round_index in range(args.rounds):
        with tempfile.TemporaryDirectory() as folder:
            state_in = os.path.join(folder, "state_in.json")
            with open(state_in, "w", encoding="utf-8") as handle:
                json.dump(state, handle)
            outputs = run_workers(args.godot, args.workers, args.matches, state_in, folder, args.seed + round_index * 31, "")
            for worker in range(args.workers):
                with open(os.path.join(folder, "worker_%d.log" % worker), encoding="utf-8", errors="replace") as handle:
                    for line in handle:
                        if "SCRIPT ERROR" in line:
                            print(line.rstrip())
            added = merge(state, outputs)
        with open(STATE, "w", encoding="utf-8", newline="\n") as handle:
            json.dump(state, handle)
        write_table(state, OUTPUT)
        print("round %d/%d: %d samples" % (round_index + 1, args.rounds, int(added)))
        sys.stdout.flush()


if __name__ == "__main__":
    main()
