"""Compose original legal mating puzzles, using python-chess only at build time.

Run with chess 1.11.2 from the project root. Generate legal games biased towards
development and attacks. At the last check, prove uniqueness by enumerating
*every* legal root move, reply and mate. No opening or game database is used.
"""
import random
import sys
from pathlib import Path
import chess

rng = random.Random(177103)
path = Path("scripts/puzzle_book.gd")
count = int(sys.argv[1]) if len(sys.argv) > 1 else 24


def mates(board, all_moves=False):
    found = []
    for move in board.legal_moves:
        if not board.gives_check(move):
            continue
        board.push(move)
        mate = board.is_checkmate()
        board.pop()
        if mate:
            found.append(move)
            if not all_moves:
                break
    return found


def continuations(board, depth, candidate):
    board.push(candidate)
    if depth == 1:
        okay = board.is_checkmate()
        board.pop()
        return [candidate] if okay else []
    lines = []
    for reply in board.legal_moves:
        board.push(reply)
        one = mates(board, all_moves=True)
        board.pop()
        if not one:
            board.pop()
            return []
        lines.append((reply, one))
    board.pop()
    if not lines:
        return []
    # Prefer a forced reply with a unique finish. A non-unique final
    # continuation still counts when rejecting a second winning first move.
    reply, choices = min(lines, key=lambda line: len(line[1]))
    return [candidate, reply, choices[0]] if len(choices) == 1 else [candidate, None]


def solution(board):
    immediate = mates(board, all_moves=True)
    if immediate:
        return immediate if len(immediate) == 1 else []
    # Only test quiet candidate roots after finding a checking solution.
    checks = [m for m in board.legal_moves if board.gives_check(m)]
    sol = []
    for first in checks:
        line = continuations(board, 2, first)
        if line and (sol or len(line) != 3):
            return []
        if line:
            sol = line
    if sol:
        for other in board.legal_moves:
            if other not in checks and continuations(board, 2, other):
                return []
    return sol


def weight(board, m):
    piece = board.piece_type_at(m.from_square)
    mid = chess.square_file(m.to_square) in (2, 3, 4, 5)
    attacking = board.is_capture(m) or board.gives_check(m)
    return (3.0 if mid else 1) * (1.8 if piece in [2, 3, 5] else 1) * (4.5 if attacking else 1)


def compose():
    groups = {k: [] for k in (0, 1, 2, 3)}
    firsts = set()
    while min(map(len, groups.values())) < count:
        b = chess.Board()
        for ply in range(62):
            if b.is_game_over():
                break
            if ply >= 7 and not b.is_check():
                group = ply % 2
                if len(groups[group]) < count or len(groups[group + 2]) < count:
                    line = solution(b)
                    if line:
                        key = (line[0].uci(), line[-1].uci())
                        group += 2 if len(line) == 3 else 0
                        if len(groups[group]) < count and key not in firsts:
                            firsts.add(key)
                            groups[group].append((" ".join(m.uci() for m in b.move_stack),
                                                  " ".join(m.uci() for m in line)))
                            print("Proved", [len(v) for v in groups.values()], flush=True)
                            break
                        if len(line) == 1:
                            break
            moves = list(b.legal_moves)
            chosen = rng.choices(moves, weights=[weight(b, m) for m in moves])[0]
            b.push(chosen)
    text = ['extends RefCounted', '## Generated with tools/compose.py. Initial game followed by a unique mating line.', 'const GAMES = [']
    for i in range(count):
        for g in [0, 3, 1, 2] if i % 2 == 0 else [1, 2, 0, 3]:
            before, line = groups[g][i]
            text.append(f'\t["{before}", "{line}"],')
    path.write_text("\n".join(text) + "\n]\n", encoding="utf8")


if __name__ == "__main__":
    compose()
