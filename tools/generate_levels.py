#!/usr/bin/env python3
"""
Генератор уровней для «Алхимической мастерской».

Строит уровни методом обратного перемешивания (unpour) от решённого
состояния — это гарантирует решаемость каждого уровня по построению.
Для дополнительной уверенности небольшие/средние уровни (<=8 колб)
дополнительно проверяются полным BFS-солвером (см. solver_is_solvable).

Логика идентична scripts/LevelGenerator.gd и scripts/LevelValidator.gd —
если меняете один файл, синхронизируйте другой.

Запуск:
    python3 tools/generate_levels.py > data/levels.json
"""
import json
import random
import sys
from collections import deque

CAPACITY = 4
ELEMENTS = list(range(8))  # 0..7 см. scripts/Elements.gd

# (level_num, colors, empty_bottles) — контрольные точки сложности из ТЗ
BREAKPOINTS = [
    (1, 3, 1),
    (10, 4, 2),
    (25, 5, 2),
    (50, 6, 2),
    (75, 7, 3),
    (100, 8, 3),
]


def difficulty_for(level_num: int):
    if level_num >= 100:
        extra = (level_num - 100) // 25
        return 8, min(3 + extra // 3, 4)
    for (a_n, a_c, a_e), (b_n, b_c, b_e) in zip(BREAKPOINTS, BREAKPOINTS[1:]):
        if a_n <= level_num <= b_n:
            t = 0.0 if b_n == a_n else (level_num - a_n) / (b_n - a_n)
            colors = round(a_c + (b_c - a_c) * t)
            empty = round(a_e + (b_e - a_e) * t)
            return max(3, min(colors, 8)), max(1, min(empty, 3))
    return 3, 1


def special_for_level(level_num: int):
    special = []
    if level_num > 10 and level_num % 6 == 0:
        special.append("frozen_bottle")
    if level_num > 40 and level_num % 9 == 0:
        special.append("chaotic_liquid")
    if level_num > 20 and level_num % 7 == 0:
        special.append("light_bonus")
    return special


def can_unpour(state, frm, to):
    a, b = state[frm], state[to]
    if not b:
        return False
    if len(a) >= CAPACITY:
        return False
    if a and a[-1] != b[-1]:
        return False
    return True


def apply_unpour(state, frm, to):
    a, b = state[frm], state[to]
    top = b[-1]
    count = 0
    for v in reversed(b):
        if v == top:
            count += 1
        else:
            break
    space = CAPACITY - len(a)
    n = min(count, space)
    for _ in range(n):
        b.pop()
        a.append(top)


def generate_level(level_num: int, num_colors: int, empty_bottles: int, rng: random.Random):
    total_bottles = num_colors + empty_bottles
    colors = ELEMENTS[:num_colors]

    solved = [[c] * CAPACITY for c in colors] + [[] for _ in range(empty_bottles)]
    shuffle_moves = round(min(max(4.0 + (level_num - 1) * 0.85, 4.0), 90.0))
    max_attempts = shuffle_moves * 12

    state = [list(b) for b in solved]
    scramble_moves = []
    attempts = 0
    while len(scramble_moves) < shuffle_moves and attempts < max_attempts:
        attempts += 1
        frm = rng.randrange(total_bottles)
        to = rng.randrange(total_bottles)
        if frm == to:
            continue
        if can_unpour(state, frm, to):
            apply_unpour(state, frm, to)
            scramble_moves.append([to, frm])

    solution = list(reversed(scramble_moves))

    return {
        "id": level_num,
        "num_bottles": total_bottles,
        "num_colors": num_colors,
        "empty_bottles": empty_bottles,
        "capacity": CAPACITY,
        "bottles": state,
        "max_moves": max(int(len(solution) * 1.6), len(solution) + 4),
        "optimal_moves": len(solution),
        "solution": solution,
        "special": special_for_level(level_num),
    }


# ---------- BFS-солвер для проверки решаемости (см. LevelValidator.gd) ----------

def is_solved(bottles):
    for b in bottles:
        if not b:
            continue
        if len(b) != CAPACITY or len(set(b)) != 1:
            return False
    return True


def can_pour(bottles, frm, to):
    a, b = bottles[frm], bottles[to]
    if not a or len(b) >= CAPACITY:
        return False
    top = a[-1]
    if b and b[-1] != top:
        return False
    if not b and len(a) == CAPACITY and len(set(a)) == 1:
        return False
    return True


def apply_pour(bottles, frm, to):
    a, b = bottles[frm], bottles[to]
    top = a[-1]
    count = 0
    for v in reversed(a):
        if v == top:
            count += 1
        else:
            break
    space = CAPACITY - len(b)
    n = min(count, space)
    for _ in range(n):
        a.pop()
        b.append(top)


def state_key(bottles):
    return "|".join(",".join(map(str, b)) for b in bottles)


def solver_is_solvable(bottles, max_states=150000) -> bool:
    start = [list(b) for b in bottles]
    if is_solved(start):
        return True
    start_key = state_key(start)
    visited = {start_key}
    queue = deque([start])
    n = len(start)
    while queue:
        if len(visited) > max_states:
            return False  # неубедительно (слишком большое пространство) -> не блокируем
        state = queue.popleft()
        for i in range(n):
            if not state[i]:
                continue
            for j in range(n):
                if i == j or not can_pour(state, i, j):
                    continue
                nxt = [list(b) for b in state]
                apply_pour(nxt, i, j)
                key = state_key(nxt)
                if key in visited:
                    continue
                if is_solved(nxt):
                    return True
                visited.add(key)
                queue.append(nxt)
    return False


def main():
    total_levels = 100
    levels = []
    for level_num in range(1, total_levels + 1):
        rng = random.Random(level_num * 1000003 + 7)
        num_colors, empty_bottles = difficulty_for(level_num)
        level = generate_level(level_num, num_colors, empty_bottles, rng)

        # Полная BFS-проверка для уровней с небольшим пространством состояний.
        if level["num_bottles"] <= 8:
            attempts = 0
            while not solver_is_solvable(level["bottles"]) and attempts < 5:
                attempts += 1
                rng = random.Random(level_num * 1000003 + 7 + attempts)
                level = generate_level(level_num, num_colors, empty_bottles, rng)
            if not solver_is_solvable(level["bottles"]):
                sys.stderr.write(f"WARNING: level {level_num} could not be verified solvable\n")

        levels.append(level)

    json.dump(levels, sys.stdout, ensure_ascii=False, indent="\t")
    print()


if __name__ == "__main__":
    main()
