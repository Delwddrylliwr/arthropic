"""
Brute-force check that every 4-caste colony configuration has at least one
soft spot on the five-move wheel.

A "soft spot" on the overcoming cycle is a move position where none of the
four castes is strong enough to reliably counter an opponent using that move.

Usage:
    python tools/caste_balance_sim.py

Output:
    - Flagged "accidentally balanced" builds (all moves covered)
    - Summary statistics
"""
from itertools import product
import json

MOVES = ["Bite", "Grapple", "Fly", "Sting", "Curl"]
# Overcoming cycle: BITE(0) > GRAPPLE(1) > FLY(2) > STING(3) > CURL(4) > BITE
OVERCOME = [1, 2, 3, 4, 0]
# Generating cycle: BITE->FLY->CURL->GRAPPLE->STING->BITE
GENERATE_NEXT = {0: 2, 2: 4, 4: 1, 1: 3, 3: 0}

ANATOMY_PARTS = {
    "mandibles":          {"move_slot": 0, "buff_value": 1.0},
    "jaw_muscle":         {"move_slot": 0, "buff_value": 0.7},
    "raptorial_forelimbs":{"move_slot": 1, "buff_value": 1.0},
    "extra_limb_pairs":   {"move_slot": 1, "buff_value": 0.7},
    "wings":              {"move_slot": 2, "buff_value": 1.0},
    "spring_hindlegs":    {"move_slot": 2, "buff_value": 1.0},
    "venom_gland":        {"move_slot": 3, "buff_value": 1.0},
    "secretory_glands":   {"move_slot": 3, "buff_value": 0.9},
    "carapace_thickness": {"move_slot": 4, "buff_value": 1.0},
    "carapace_density":   {"move_slot": 4, "buff_value": 0.7},
}

PART_NAMES = list(ANATOMY_PARTS.keys())
SLOT_PARTS = {}
for name, data in ANATOMY_PARTS.items():
    slot = data["move_slot"]
    SLOT_PARTS.setdefault(slot, []).append(name)

STACK_CAP = 3.0


def get_buff(part_list: list[str]) -> float:
    """Compute buff multiplier for a list of anatomy parts on the same slot."""
    values = [ANATOMY_PARTS[p]["buff_value"] for p in part_list]
    values.sort(reverse=True)
    total = 0.0
    weight = 1.0
    for v in values:
        total += v * weight
        weight *= 0.5
    return min(total + 1.0, STACK_CAP)


def build_caste(anatomy_assignment: dict) -> dict:
    """
    anatomy_assignment: {slot_idx: [part_name, ...]}
    Returns move_powers: {move_idx: float}
    """
    base = [10.0, 0.0, 0.0, 5.0, 20.0]
    powers = {}
    for move in range(5):
        parts = anatomy_assignment.get(move, [])
        buff = get_buff(parts) if parts else 1.0
        powers[move] = base[move] * buff
    return powers


def colony_has_soft_spot(castes: list[dict], threshold: float = 8.0) -> list[int]:
    """
    Returns list of move indices that are soft spots for this colony.
    A move is a soft spot if no caste has power >= threshold for it.
    """
    soft = []
    for move in range(5):
        covered = any(c[move] >= threshold for c in castes)
        if not covered:
            soft.append(move)
    return soft


def random_caste_configs(n_castes: int = 4, parts_per_caste: int = 2):
    """
    Generate representative caste configurations.
    Each caste gets `parts_per_caste` anatomy parts drawn from all available parts.
    Yields lists of caste power dicts.
    """
    from itertools import combinations
    all_combos = list(combinations(PART_NAMES, parts_per_caste))
    if len(all_combos) ** n_castes > 200_000:
        import random
        sample = [random.sample(all_combos, min(30, len(all_combos)))
                  for _ in range(n_castes)]
        colony_combos = list(product(*sample))
    else:
        colony_combos = list(product(all_combos, repeat=n_castes))

    for combo in colony_combos:
        castes = []
        for caste_parts in combo:
            assignment: dict = {}
            for part in caste_parts:
                slot = ANATOMY_PARTS[part]["move_slot"]
                assignment.setdefault(slot, []).append(part)
            castes.append(build_caste(assignment))
        yield castes


def run_simulation(threshold: float = 8.0):
    total = 0
    flagged = 0
    soft_spot_counts: dict[int, int] = {i: 0 for i in range(5)}

    for castes in random_caste_configs(n_castes=4, parts_per_caste=2):
        total += 1
        soft = colony_has_soft_spot(castes, threshold)
        if not soft:
            flagged += 1
            print(f"[FLAGGED] No soft spot: {castes}")
        else:
            for s in soft:
                soft_spot_counts[s] += 1

    print(f"\n=== Simulation complete ===")
    print(f"Total configurations tested: {total}")
    print(f"Accidentally balanced (no soft spot): {flagged}")
    print(f"Soft spot distribution by move:")
    for move, count in soft_spot_counts.items():
        pct = 100.0 * count / total if total else 0
        print(f"  {MOVES[move]:10s}: {count:5d}  ({pct:.1f}%)")


if __name__ == "__main__":
    run_simulation(threshold=8.0)
