"""
Generates the stat table for all anatomy part combinations and prints it.
Optionally writes .tres files via export_to_godot.py

Usage:
    python tools/anatomy_generator.py
    python tools/anatomy_generator.py --export
"""
import sys
from itertools import combinations

ANATOMY_PARTS = {
    "mandibles":          {"move_slot": 0, "buff_value": 1.0, "display_name": "Mandibles"},
    "jaw_muscle":         {"move_slot": 0, "buff_value": 0.7, "display_name": "Jaw Muscle"},
    "raptorial_forelimbs":{"move_slot": 1, "buff_value": 1.0, "display_name": "Raptorial Forelimbs"},
    "extra_limb_pairs":   {"move_slot": 1, "buff_value": 0.7, "display_name": "Extra Limb Pairs"},
    "wings":              {"move_slot": 2, "buff_value": 1.0, "display_name": "Wings"},
    "spring_hindlegs":    {"move_slot": 2, "buff_value": 1.0, "display_name": "Spring-Loaded Hindlegs"},
    "venom_gland":        {"move_slot": 3, "buff_value": 1.0, "display_name": "Venom Gland"},
    "secretory_glands":   {"move_slot": 3, "buff_value": 0.9, "display_name": "Secretory Glands"},
    "carapace_thickness": {"move_slot": 4, "buff_value": 1.0, "display_name": "Carapace Thickness"},
    "carapace_density":   {"move_slot": 4, "buff_value": 0.7, "display_name": "Carapace Density"},
}

MOVES = ["Bite", "Grapple", "Fly", "Sting", "Curl"]
BASE_POWER = [10.0, 0.0, 0.0, 5.0, 20.0]
STACK_CAP = 3.0


def get_buff(parts: list) -> float:
    values = sorted([ANATOMY_PARTS[p]["buff_value"] for p in parts], reverse=True)
    total = 0.0
    weight = 1.0
    for v in values:
        total += v * weight
        weight *= 0.5
    return min(total + 1.0, STACK_CAP)


def stat_table(part_names: list) -> dict:
    """Returns effective power per move for a given set of anatomy parts."""
    by_slot: dict = {}
    for p in part_names:
        slot = ANATOMY_PARTS[p]["move_slot"]
        by_slot.setdefault(slot, []).append(p)
    result = {}
    for move_idx in range(5):
        group = by_slot.get(move_idx, [])
        buff = get_buff(group) if group else 1.0
        result[MOVES[move_idx]] = round(BASE_POWER[move_idx] * buff, 2)
    return result


def print_table():
    header = f"{'Parts':<45}" + "".join(f"{m:>10}" for m in MOVES)
    print(header)
    print("-" * len(header))

    part_list = list(ANATOMY_PARTS.keys())
    # Single parts
    for p in part_list:
        stats = stat_table([p])
        row = f"{p:<45}" + "".join(f"{stats[m]:>10.1f}" for m in MOVES)
        print(row)

    print()
    # Two-part combinations
    print("Two-part combinations:")
    print(header)
    print("-" * len(header))
    for combo in combinations(part_list, 2):
        stats = stat_table(list(combo))
        label = " + ".join(combo)
        row = f"{label:<45}" + "".join(f"{stats[m]:>10.1f}" for m in MOVES)
        print(row)


if __name__ == "__main__":
    print_table()

    if "--export" in sys.argv:
        from export_to_godot import export_all
        export_all(ANATOMY_PARTS)
        print("\nExported .tres files to resources/anatomy_parts/")
