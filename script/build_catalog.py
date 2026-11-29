#!/usr/bin/env python3
"""Write assets/tricks/catalog.json. Numbers are checked by the Dart engine."""

import json
from pathlib import Path

tricks = []


def add(trick):
    assert len(trick["acceptance"]) >= 5
    assert 2 <= len(trick["steps"]) <= 4
    tricks.append(trick)


def acc(args, steps, final):
    return {"args": args, "steps": steps, "final": final}


add({
    "id": "k-one-more",
    "grade": "K",
    "operation": "addition",
    "title": "One more",
    "appliesWhen": "You know a number from 0 to 9 and need the next one.",
    "notWhen": "You are adding more than 1. Count on for those.",
    "steps": [
        {"n": 1, "title": "Start", "body": "Say the number you already have."},
        {"n": 2, "title": "Next", "body": "The next counting number is one more."},
    ],
    "example": {
        "prompt": "7 + 1",
        "pieces": [
            {"text": "7", "step": 1},
            {"text": " + 1", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Start at 7"},
            {"step": 2, "text": "One more is 8"},
        ],
    },
    "shortRange": "Start at 0 through 4.",
    "standardRange": "Start at 0 through 9.",
    "ready": True,
    "acceptance": [
        acc({"n": 3}, ["3", "4"], "4"),
        acc({"n": 0}, ["0", "1"], "1"),
        acc({"n": 4}, ["4", "5"], "5"),
        acc({"n": 7}, ["7", "8"], "8"),
        acc({"n": 9}, ["9", "10"], "10"),
    ],
})
add({
    "id": "k-one-less",
    "grade": "K",
    "operation": "subtraction",
    "title": "One less",
    "appliesWhen": "You know a number from 1 to 10 and need the one just before it.",
    "notWhen": "You are taking away more than 1. Count back for those.",
    "steps": [
        {"n": 1, "title": "Start", "body": "Say the number you already have."},
        {"n": 2, "title": "Before", "body": "The counting number just before it is one less."},
    ],
    "example": {
        "prompt": "7 − 1",
        "pieces": [
            {"text": "7", "step": 1},
            {"text": " − 1", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Start at 7"},
            {"step": 2, "text": "One less is 6"},
        ],
    },
    "shortRange": "Start at 1 through 5.",
    "standardRange": "Start at 1 through 10.",
    "ready": True,
    "acceptance": [
        acc({"n": 7}, ["7", "6"], "6"),
        acc({"n": 1}, ["1", "0"], "0"),
        acc({"n": 5}, ["5", "4"], "4"),
        acc({"n": 10}, ["10", "9"], "9"),
        acc({"n": 3}, ["3", "2"], "2"),
    ],
})
add({
    "id": "k-count-on",
    "grade": "K",
    "operation": "addition",
    "title": "Count on",
    "appliesWhen": "You add 2 or 3 to a larger number, and the total stays within 10.",
    "notWhen": "You are adding 1. That is just one more.",
    "steps": [
        {"n": 1, "title": "First count", "body": "Start at the larger number and say the next one."},
        {"n": 2, "title": "Land", "body": "Keep counting the smaller number. The last number you say is the total."},
    ],
    "example": {
        "prompt": "6 + 2",
        "pieces": [
            {"text": "6", "step": 1},
            {"text": " + 2", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Next is 7"},
            {"step": 2, "text": "6 + 2 = 8"},
        ],
    },
    "shortRange": "Add 2, totals up to 5.",
    "standardRange": "Add 2 or 3, totals up to 10.",
    "ready": True,
    "acceptance": [
        acc({"start": 6, "hops": 2}, ["7", "8"], "8"),
        acc({"start": 4, "hops": 2}, ["5", "6"], "6"),
        acc({"start": 5, "hops": 3}, ["6", "8"], "8"),
        acc({"start": 2, "hops": 2}, ["3", "4"], "4"),
        acc({"start": 7, "hops": 3}, ["8", "10"], "10"),
    ],
})
add({
    "id": "k-count-back",
    "grade": "K",
    "operation": "subtraction",
    "title": "Count back",
    "appliesWhen": "You take away 2 or 3 from a number up to 10.",
    "notWhen": "You are taking away 1. That is one less.",
    "steps": [
        {"n": 1, "title": "First count", "body": "Start at the number and say the one just before it."},
        {"n": 2, "title": "Land", "body": "Keep counting back. The last number you say is what is left."},
    ],
    "example": {
        "prompt": "8 − 2",
        "pieces": [
            {"text": "8", "step": 1},
            {"text": " − 2", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Before is 7"},
            {"step": 2, "text": "8 − 2 = 6"},
        ],
    },
    "shortRange": "Take away 2 from 2 through 5.",
    "standardRange": "Take away 2 or 3 from numbers up to 10.",
    "ready": True,
    "acceptance": [
        acc({"start": 8, "hops": 2}, ["7", "6"], "6"),
        acc({"start": 5, "hops": 2}, ["4", "3"], "3"),
        acc({"start": 9, "hops": 3}, ["8", "6"], "6"),
        acc({"start": 3, "hops": 2}, ["2", "1"], "1"),
        acc({"start": 10, "hops": 3}, ["9", "7"], "7"),
    ],
})
add({
    "id": "k-pairs-5",
    "grade": "K",
    "operation": "addition",
    "title": "Pairs to 5",
    "appliesWhen": "You know one number from 0 to 5 and need the partner that makes 5.",
    "notWhen": "The two numbers do not make 5. Add those directly.",
    "steps": [
        {"n": 1, "title": "Find the gap", "body": "Subtract the number you have from 5."},
        {"n": 2, "title": "Check the pair", "body": "Add your number and the gap. The total is 5."},
    ],
    "example": {
        "prompt": "2 + ? = 5",
        "pieces": [
            {"text": "2", "step": 1},
            {"text": " + ? = ", "step": 0},
            {"text": "5", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "2 needs 3"},
            {"step": 2, "text": "2 + 3 = 5"},
        ],
    },
    "shortRange": "Partners for 1 through 3.",
    "standardRange": "Partners for 0 through 5.",
    "ready": True,
    "acceptance": [
        acc({"n": 2}, ["3", "5"], "3"),
        acc({"n": 0}, ["5", "5"], "5"),
        acc({"n": 4}, ["1", "5"], "1"),
        acc({"n": 5}, ["0", "5"], "0"),
        acc({"n": 1}, ["4", "5"], "4"),
    ],
})
add({
    "id": "k-pairs-10",
    "grade": "K",
    "operation": "addition",
    "title": "Pairs to 10",
    "appliesWhen": "You know one number from 0 to 9 and need the partner that makes 10.",
    "notWhen": "The two numbers do not make 10, such as 6 + 6. Add those directly.",
    "steps": [
        {"n": 1, "title": "Find the gap", "body": "Subtract the number you have from 10."},
        {"n": 2, "title": "Check the pair", "body": "Add your number and the gap. The total is 10."},
    ],
    "example": {
        "prompt": "3 + ? = 10",
        "pieces": [
            {"text": "3", "step": 1},
            {"text": " + ? = ", "step": 0},
            {"text": "10", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "3 needs 7"},
            {"step": 2, "text": "3 + 7 = 10"},
        ],
    },
    "shortRange": "Partners for 1 through 5.",
    "standardRange": "Partners for 0 through 9.",
    "ready": True,
    "acceptance": [
        acc({"n": 3}, ["7", "10"], "7"),
        acc({"n": 1}, ["9", "10"], "9"),
        acc({"n": 8}, ["2", "10"], "2"),
        acc({"n": 5}, ["5", "10"], "5"),
        acc({"n": 0}, ["10", "10"], "10"),
    ],
})
add({
    "id": "k-doubles",
    "grade": "K",
    "operation": "addition",
    "title": "Doubles",
    "appliesWhen": "You add a number from 1 to 5 to itself.",
    "notWhen": "The two numbers are different, such as 3 + 4.",
    "steps": [
        {"n": 1, "title": "Same again", "body": "The other number is the same as the one you have."},
        {"n": 2, "title": "Add them", "body": "Add the number to itself."},
    ],
    "example": {
        "prompt": "4 + 4",
        "pieces": [
            {"text": "4", "step": 1},
            {"text": " + 4", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Same again is 4"},
            {"step": 2, "text": "4 + 4 = 8"},
        ],
    },
    "shortRange": "1 + 1 and 2 + 2.",
    "standardRange": "Doubles from 1 + 1 through 5 + 5.",
    "ready": True,
    "acceptance": [
        acc({"n": 4}, ["4", "8"], "8"),
        acc({"n": 1}, ["1", "2"], "2"),
        acc({"n": 2}, ["2", "4"], "4"),
        acc({"n": 3}, ["3", "6"], "6"),
        acc({"n": 5}, ["5", "10"], "10"),
    ],
})
add({
    "id": "k-part-whole",
    "grade": "K",
    "operation": "addition",
    "title": "Parts of a whole",
    "appliesWhen": "You know the whole, from 6 to 9, and one part. Find the other part.",
    "notWhen": "The whole is 5 or 10. Use the pair for that total.",
    "steps": [
        {"n": 1, "title": "The whole", "body": "Say how many there are altogether."},
        {"n": 2, "title": "The other part", "body": "Take the part you know away from the whole."},
    ],
    "example": {
        "prompt": "3 + ? = 8",
        "pieces": [
            {"text": "3", "step": 2},
            {"text": " + ? = ", "step": 0},
            {"text": "8", "step": 1},
        ],
        "notes": [
            {"step": 1, "text": "The whole is 8"},
            {"step": 2, "text": "The other part is 5"},
        ],
    },
    "shortRange": "Wholes of 6 and 7.",
    "standardRange": "Wholes from 6 through 9.",
    "ready": True,
    "acceptance": [
        acc({"whole": 8, "part": 3}, ["8", "5"], "5"),
        acc({"whole": 6, "part": 2}, ["6", "4"], "4"),
        acc({"whole": 7, "part": 1}, ["7", "6"], "6"),
        acc({"whole": 9, "part": 4}, ["9", "5"], "5"),
        acc({"whole": 6, "part": 5}, ["6", "1"], "1"),
    ],
})

add({
    "id": "g1-doubles",
    "grade": "1",
    "operation": "addition",
    "title": "Doubles to 10",
    "appliesWhen": "You add a number from 6 to 10 to itself.",
    "notWhen": "The double is 5 + 5 or smaller. Those belong with the earlier doubles.",
    "steps": [
        {"n": 1, "title": "Same again", "body": "The other number is the same as the one you have."},
        {"n": 2, "title": "Add them", "body": "Add the number to itself."},
    ],
    "example": {
        "prompt": "7 + 7",
        "pieces": [
            {"text": "7", "step": 1},
            {"text": " + 7", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Same again is 7"},
            {"step": 2, "text": "7 + 7 = 14"},
        ],
    },
    "shortRange": "6 + 6 and 7 + 7.",
    "standardRange": "Doubles from 6 + 6 through 10 + 10.",
    "ready": True,
    "acceptance": [
        acc({"n": 6}, ["6", "12"], "12"),
        acc({"n": 7}, ["7", "14"], "14"),
        acc({"n": 8}, ["8", "16"], "16"),
        acc({"n": 9}, ["9", "18"], "18"),
        acc({"n": 10}, ["10", "20"], "20"),
    ],
})
add({
    "id": "g1-near-doubles",
    "grade": "1",
    "operation": "addition",
    "title": "Near doubles",
    "appliesWhen": "The two numbers are neighbors, from 5 + 6 through 9 + 10.",
    "notWhen": "The numbers are equal, or more than 1 apart.",
    "steps": [
        {"n": 1, "title": "The double", "body": "Double the smaller number."},
        {"n": 2, "title": "One more", "body": "Add 1 to that double."},
    ],
    "example": {
        "prompt": "6 + 7",
        "pieces": [
            {"text": "6", "step": 1},
            {"text": " + 7", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "6 + 6 = 12"},
            {"step": 2, "text": "12 + 1 = 13"},
        ],
    },
    "shortRange": "5 + 6 and 6 + 7.",
    "standardRange": "Neighbors from 5 + 6 through 9 + 10.",
    "ready": True,
    "acceptance": [
        acc({"n": 5}, ["10", "11"], "11"),
        acc({"n": 6}, ["12", "13"], "13"),
        acc({"n": 7}, ["14", "15"], "15"),
        acc({"n": 8}, ["16", "17"], "17"),
        acc({"n": 9}, ["18", "19"], "19"),
    ],
})

bridge_steps = [
    {"n": 1, "title": "Reach 10", "body": "See how many the first number still needs to make 10."},
    {"n": 2, "title": "Split the other number", "body": "Take that many away from the second number."},
    {"n": 3, "title": "Add the leftover", "body": "Add what remains to 10."},
]
add({
    "id": "g1-make-10",
    "grade": "1",
    "operation": "addition",
    "title": "Make 10",
    "appliesWhen": "You add two one-digit numbers and the total is more than 10.",
    "notWhen": "The total is 10 or less, such as 4 + 5. Add those in one move.",
    "steps": bridge_steps,
    "example": {
        "prompt": "8 + 7",
        "pieces": [
            {"text": "8", "step": 1},
            {"text": " + ", "step": 0},
            {"text": "7", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "8 needs 2"},
            {"step": 2, "text": "7 leaves 5"},
            {"step": 3, "text": "10 + 5 = 15"},
        ],
    },
    "shortRange": "The first number is 8 or 9.",
    "standardRange": "Both numbers are from 2 to 9, and the total is over 10.",
    "ready": True,
    "acceptance": [
        acc({"a": 8, "b": 7}, ["2", "5", "15"], "15"),
        acc({"a": 9, "b": 6}, ["1", "5", "15"], "15"),
        acc({"a": 7, "b": 5}, ["3", "2", "12"], "12"),
        acc({"a": 6, "b": 8}, ["4", "4", "14"], "14"),
        acc({"a": 9, "b": 9}, ["1", "8", "18"], "18"),
    ],
})
add({
    "id": "g1-add-20",
    "grade": "1",
    "operation": "addition",
    "title": "Add within 20",
    "appliesWhen": "You add two one-digit numbers, the total stays within 20, and it crosses 10.",
    "notWhen": "The total is 10 or less. Those sums do not need a split.",
    "steps": [
        {"n": 1, "title": "Reach 10", "body": "Find the gap from the first number up to 10."},
        {"n": 2, "title": "Leftover", "body": "Subtract that gap from the second number."},
        {"n": 3, "title": "Finish", "body": "Add the leftover to 10. The total stays under 20."},
    ],
    "example": {
        "prompt": "9 + 6",
        "pieces": [
            {"text": "9", "step": 1},
            {"text": " + ", "step": 0},
            {"text": "6", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "9 needs 1"},
            {"step": 2, "text": "6 leaves 5"},
            {"step": 3, "text": "10 + 5 = 15"},
        ],
    },
    "shortRange": "One number is 8 or 9.",
    "standardRange": "Totals from 11 through 18.",
    "ready": True,
    "acceptance": [
        acc({"a": 9, "b": 4}, ["1", "3", "13"], "13"),
        acc({"a": 8, "b": 5}, ["2", "3", "13"], "13"),
        acc({"a": 7, "b": 7}, ["3", "4", "14"], "14"),
        acc({"a": 6, "b": 6}, ["4", "2", "12"], "12"),
        acc({"a": 5, "b": 9}, ["5", "4", "14"], "14"),
    ],
})
add({
    "id": "g1-pairs-20",
    "grade": "1",
    "operation": "addition",
    "title": "Pairs to 20",
    "appliesWhen": "You know one number from 0 to 20 and need the partner that makes 20.",
    "notWhen": "The two numbers do not make 20.",
    "steps": [
        {"n": 1, "title": "Find the gap", "body": "Subtract the number you have from 20."},
        {"n": 2, "title": "Check the pair", "body": "Add your number and the gap. The total is 20."},
    ],
    "example": {
        "prompt": "13 + ? = 20",
        "pieces": [
            {"text": "13", "step": 1},
            {"text": " + ? = ", "step": 0},
            {"text": "20", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "13 needs 7"},
            {"step": 2, "text": "13 + 7 = 20"},
        ],
    },
    "shortRange": "Partners for 10 through 15.",
    "standardRange": "Partners for 0 through 20.",
    "ready": True,
    "acceptance": [
        acc({"n": 13}, ["7", "20"], "7"),
        acc({"n": 8}, ["12", "20"], "12"),
        acc({"n": 20}, ["0", "20"], "0"),
        acc({"n": 0}, ["20", "20"], "20"),
        acc({"n": 15}, ["5", "20"], "5"),
    ],
})
add({
    "id": "g1-think-add",
    "grade": "1",
    "operation": "subtraction",
    "title": "Think addition",
    "appliesWhen": "You subtract within 20, and both parts are one-digit numbers.",
    "notWhen": "You already know it as one less or ten less.",
    "steps": [
        {"n": 1, "title": "The partner", "body": "Ask what you add to the smaller number to make the total."},
        {"n": 2, "title": "The difference", "body": "That partner is the answer to the subtraction."},
    ],
    "example": {
        "prompt": "15 − 7",
        "pieces": [
            {"text": "15", "step": 1},
            {"text": " − 7", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "7 + 8 = 15"},
            {"step": 2, "text": "15 − 7 = 8"},
        ],
    },
    "shortRange": "Totals from 11 through 14.",
    "standardRange": "Totals from 11 through 18, both parts from 2 to 9.",
    "ready": True,
    "acceptance": [
        acc({"total": 15, "part": 7}, ["8", "8"], "8"),
        acc({"total": 12, "part": 5}, ["7", "7"], "7"),
        acc({"total": 18, "part": 9}, ["9", "9"], "9"),
        acc({"total": 11, "part": 3}, ["8", "8"], "8"),
        acc({"total": 16, "part": 8}, ["8", "8"], "8"),
    ],
})
add({
    "id": "g1-ten-more",
    "grade": "1",
    "operation": "addition",
    "title": "Ten more",
    "appliesWhen": "You add 10 to a number from 10 to 90.",
    "notWhen": "You are adding a number that is not 10.",
    "steps": [
        {"n": 1, "title": "The tens", "body": "See how many tens the number has."},
        {"n": 2, "title": "One more ten", "body": "The ones stay the same. The tens go up by 1."},
    ],
    "example": {
        "prompt": "24 + 10",
        "pieces": [
            {"text": "24", "step": 1},
            {"text": " + 10", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "2 tens"},
            {"step": 2, "text": "24 + 10 = 34"},
        ],
    },
    "shortRange": "Numbers from 10 to 40.",
    "standardRange": "Numbers from 10 to 90.",
    "ready": True,
    "acceptance": [
        acc({"n": 24}, ["2", "34"], "34"),
        acc({"n": 10}, ["1", "20"], "20"),
        acc({"n": 47}, ["4", "57"], "57"),
        acc({"n": 90}, ["9", "100"], "100"),
        acc({"n": 63}, ["6", "73"], "73"),
    ],
})
add({
    "id": "g1-ten-less",
    "grade": "1",
    "operation": "subtraction",
    "title": "Ten less",
    "appliesWhen": "You subtract 10 from a number from 10 to 99.",
    "notWhen": "You are taking away a number that is not 10.",
    "steps": [
        {"n": 1, "title": "The tens", "body": "See how many tens the number has."},
        {"n": 2, "title": "One less ten", "body": "The ones stay the same. The tens go down by 1."},
    ],
    "example": {
        "prompt": "47 − 10",
        "pieces": [
            {"text": "47", "step": 1},
            {"text": " − 10", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "4 tens"},
            {"step": 2, "text": "47 − 10 = 37"},
        ],
    },
    "shortRange": "Numbers from 10 to 40.",
    "standardRange": "Numbers from 10 to 99.",
    "ready": True,
    "acceptance": [
        acc({"n": 47}, ["4", "37"], "37"),
        acc({"n": 10}, ["1", "0"], "0"),
        acc({"n": 25}, ["2", "15"], "15"),
        acc({"n": 80}, ["8", "70"], "70"),
        acc({"n": 99}, ["9", "89"], "89"),
    ],
})
add({
    "id": "g1-add-tens",
    "grade": "1",
    "operation": "addition",
    "title": "Add tens",
    "appliesWhen": "Both numbers are multiples of 10, and the total is at most 90.",
    "notWhen": "Either number has ones, such as 40 + 3.",
    "steps": [
        {"n": 1, "title": "Add the tens", "body": "Add how many tens each number has."},
        {"n": 2, "title": "Write the tens", "body": "That many tens is the total."},
    ],
    "example": {
        "prompt": "40 + 30",
        "pieces": [
            {"text": "40", "step": 1},
            {"text": " + 30", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "4 + 3 = 7"},
            {"step": 2, "text": "7 tens is 70"},
        ],
    },
    "shortRange": "Tens from 1 through 4.",
    "standardRange": "Tens from 1 through 9, total at most 9 tens.",
    "ready": True,
    "acceptance": [
        acc({"a": 4, "b": 3}, ["7", "70"], "70"),
        acc({"a": 2, "b": 5}, ["7", "70"], "70"),
        acc({"a": 1, "b": 1}, ["2", "20"], "20"),
        acc({"a": 6, "b": 3}, ["9", "90"], "90"),
        acc({"a": 5, "b": 4}, ["9", "90"], "90"),
    ],
})
add({
    "id": "g1-sub-tens",
    "grade": "1",
    "operation": "subtraction",
    "title": "Subtract tens",
    "appliesWhen": "Both numbers are multiples of 10, and you subtract the smaller from the larger.",
    "notWhen": "Either number has ones, such as 80 − 3.",
    "steps": [
        {"n": 1, "title": "Subtract the tens", "body": "Subtract how many tens."},
        {"n": 2, "title": "Write the tens", "body": "That many tens is what is left."},
    ],
    "example": {
        "prompt": "80 − 30",
        "pieces": [
            {"text": "80", "step": 1},
            {"text": " − 30", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "8 − 3 = 5"},
            {"step": 2, "text": "5 tens is 50"},
        ],
    },
    "shortRange": "Tens from 1 through 4.",
    "standardRange": "Tens from 1 through 9.",
    "ready": True,
    "acceptance": [
        acc({"a": 8, "b": 3}, ["5", "50"], "50"),
        acc({"a": 9, "b": 4}, ["5", "50"], "50"),
        acc({"a": 7, "b": 2}, ["5", "50"], "50"),
        acc({"a": 6, "b": 1}, ["5", "50"], "50"),
        acc({"a": 4, "b": 4}, ["0", "0"], "0"),
    ],
})
add({
    "id": "g2-bridge-ten",
    "grade": "2",
    "operation": "addition",
    "title": "Add across a ten",
    "appliesWhen": "You add a one-digit number to a two-digit number and cross the next ten.",
    "notWhen": "The ones do not cross the next ten, such as 32 + 4.",
    "steps": [
        {"n": 1, "title": "Reach the ten", "body": "See how many the first number needs to reach the next ten."},
        {"n": 2, "title": "Leftover", "body": "Take that many away from the one-digit number."},
        {"n": 3, "title": "Add the leftover", "body": "Add what remains to the ten you landed on."},
    ],
    "example": {
        "prompt": "28 + 6",
        "pieces": [
            {"text": "28", "step": 1},
            {"text": " + ", "step": 0},
            {"text": "6", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "28 needs 2"},
            {"step": 2, "text": "6 leaves 4"},
            {"step": 3, "text": "30 + 4 = 34"},
        ],
    },
    "shortRange": "The ones digit is 5 through 8.",
    "standardRange": "Totals stay under 100.",
    "ready": True,
    "acceptance": [
        acc({"n": 28, "b": 6}, ["2", "4", "34"], "34"),
        acc({"n": 46, "b": 7}, ["4", "3", "53"], "53"),
        acc({"n": 35, "b": 8}, ["5", "3", "43"], "43"),
        acc({"n": 19, "b": 3}, ["1", "2", "22"], "22"),
        acc({"n": 52, "b": 9}, ["8", "1", "61"], "61"),
    ],
})
add({
    "id": "g2-plus-tens",
    "grade": "2",
    "operation": "addition",
    "title": "Add tens to a number",
    "appliesWhen": "You add a multiple of 10 to a two-digit number, and the total stays under 100.",
    "notWhen": "Both numbers are one-digit, or the addend is not a multiple of 10.",
    "steps": [
        {"n": 1, "title": "Add the tens", "body": "Add the tens. The ones do not change."},
        {"n": 2, "title": "Write it", "body": "Put the ones back on the new tens."},
    ],
    "example": {
        "prompt": "46 + 30",
        "pieces": [
            {"text": "46", "step": 1},
            {"text": " + 30", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "4 + 3 = 7"},
            {"step": 2, "text": "46 + 30 = 76"},
        ],
    },
    "shortRange": "The starting number is under 40.",
    "standardRange": "Totals stay under 100.",
    "ready": True,
    "acceptance": [
        acc({"n": 46, "t": 3}, ["7", "76"], "76"),
        acc({"n": 25, "t": 4}, ["6", "65"], "65"),
        acc({"n": 18, "t": 2}, ["3", "38"], "38"),
        acc({"n": 70, "t": 2}, ["9", "90"], "90"),
        acc({"n": 53, "t": 1}, ["6", "63"], "63"),
    ],
})
add({
    "id": "g2-minus-tens",
    "grade": "2",
    "operation": "subtraction",
    "title": "Subtract tens",
    "appliesWhen": "You subtract a multiple of 10 from a two-digit number.",
    "notWhen": "You are taking away ones, such as 76 − 3.",
    "steps": [
        {"n": 1, "title": "Subtract the tens", "body": "Subtract the tens. The ones stay put."},
        {"n": 2, "title": "Write it", "body": "Put the ones back on the tens that are left."},
    ],
    "example": {
        "prompt": "76 − 30",
        "pieces": [
            {"text": "76", "step": 1},
            {"text": " − 30", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "7 − 3 = 4"},
            {"step": 2, "text": "76 − 30 = 46"},
        ],
    },
    "shortRange": "The starting tens are 1 through 4.",
    "standardRange": "Two-digit numbers, taking away whole tens.",
    "ready": True,
    "acceptance": [
        acc({"n": 76, "t": 3}, ["4", "46"], "46"),
        acc({"n": 85, "t": 2}, ["6", "65"], "65"),
        acc({"n": 40, "t": 1}, ["3", "30"], "30"),
        acc({"n": 93, "t": 5}, ["4", "43"], "43"),
        acc({"n": 60, "t": 6}, ["0", "0"], "0"),
    ],
})
add({
    "id": "g2-bridge-back",
    "grade": "2",
    "operation": "subtraction",
    "title": "Subtract across a ten",
    "appliesWhen": "You subtract a one-digit number and have to cross the ten.",
    "notWhen": "The ones you have are enough, such as 48 − 3.",
    "steps": [
        {"n": 1, "title": "Land on the ten", "body": "Take away the ones you already have and land on the ten."},
        {"n": 2, "title": "Still to take", "body": "See how many of the subtraction are still left."},
        {"n": 3, "title": "Take the rest", "body": "Subtract that leftover from the ten."},
    ],
    "example": {
        "prompt": "42 − 5",
        "pieces": [
            {"text": "42", "step": 1},
            {"text": " − 5", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "42 − 2 = 40"},
            {"step": 2, "text": "3 still to take"},
            {"step": 3, "text": "40 − 3 = 37"},
        ],
    },
    "shortRange": "The ones digit is 1 through 4.",
    "standardRange": "Two-digit numbers, subtracting 1 through 9 across a ten.",
    "ready": True,
    "acceptance": [
        acc({"n": 42, "b": 5}, ["40", "3", "37"], "37"),
        acc({"n": 31, "b": 4}, ["30", "3", "27"], "27"),
        acc({"n": 64, "b": 7}, ["60", "3", "57"], "57"),
        acc({"n": 25, "b": 8}, ["20", "3", "17"], "17"),
        acc({"n": 93, "b": 5}, ["90", "2", "88"], "88"),
    ],
})
add({
    "id": "g2-pairs-100",
    "grade": "2",
    "operation": "addition",
    "title": "Pairs to 100",
    "appliesWhen": "You know a multiple of 10 and need the multiple of 10 that makes 100.",
    "notWhen": "The number is not a multiple of 10, such as 30 + 65.",
    "steps": [
        {"n": 1, "title": "The tens gap", "body": "See how many more tens make 10 tens."},
        {"n": 2, "title": "Check", "body": "Those tens and the number you started with make 100."},
    ],
    "example": {
        "prompt": "30 + ? = 100",
        "pieces": [
            {"text": "30", "step": 1},
            {"text": " + ? = ", "step": 0},
            {"text": "100", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "3 needs 7"},
            {"step": 2, "text": "30 + 70 = 100"},
        ],
    },
    "shortRange": "2 through 6 tens.",
    "standardRange": "0 through 10 tens.",
    "ready": True,
    "acceptance": [
        acc({"t": 3}, ["7", "100"], "70"),
        acc({"t": 8}, ["2", "100"], "20"),
        acc({"t": 10}, ["0", "100"], "0"),
        acc({"t": 0}, ["10", "100"], "100"),
        acc({"t": 5}, ["5", "100"], "50"),
    ],
})
add({
    "id": "g2-three-add",
    "grade": "2",
    "operation": "addition",
    "title": "Add three numbers",
    "appliesWhen": "Two of the three one-digit numbers make 10.",
    "notWhen": "No pair makes 10. Add them in any order.",
    "steps": [
        {"n": 1, "title": "Make 10", "body": "Add the pair that makes 10."},
        {"n": 2, "title": "Add the rest", "body": "Add the leftover number to 10."},
    ],
    "example": {
        "prompt": "6 + 7 + 3",
        "pieces": [
            {"text": "6", "step": 2},
            {"text": " + 7 + 3", "step": 1},
        ],
        "notes": [
            {"step": 1, "text": "7 + 3 = 10"},
            {"step": 2, "text": "10 + 6 = 16"},
        ],
    },
    "shortRange": "The leftover is 1 through 5.",
    "standardRange": "Each number is from 1 to 9.",
    "ready": True,
    "acceptance": [
        acc({"pair": 7, "extra": 6}, ["10", "16"], "16"),
        acc({"pair": 4, "extra": 9}, ["10", "19"], "19"),
        acc({"pair": 1, "extra": 2}, ["10", "12"], "12"),
        acc({"pair": 8, "extra": 5}, ["10", "15"], "15"),
        acc({"pair": 5, "extra": 5}, ["10", "15"], "15"),
    ],
})
add({
    "id": "g2-near-100",
    "grade": "2",
    "operation": "addition",
    "title": "Near 100",
    "appliesWhen": "Both numbers are from 91 to 99.",
    "notWhen": "A number is more than 10 away from 100, such as 80 + 70.",
    "steps": [
        {"n": 1, "title": "First gap", "body": "See how far the first number is under 100."},
        {"n": 2, "title": "Second gap", "body": "See how far the second number is under 100."},
        {"n": 3, "title": "Combine the gaps", "body": "Add the two gaps."},
        {"n": 4, "title": "Take them off 200", "body": "Subtract that sum from 200."},
    ],
    "example": {
        "prompt": "97 + 96",
        "pieces": [
            {"text": "97", "step": 1},
            {"text": " + ", "step": 0},
            {"text": "96", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "97 is 3 under 100"},
            {"step": 2, "text": "96 is 4 under 100"},
            {"step": 3, "text": "The gaps add to 7"},
            {"step": 4, "text": "200 − 7 = 193"},
        ],
    },
    "shortRange": "Both numbers are from 95 to 99.",
    "standardRange": "Both numbers are from 91 to 99.",
    "ready": True,
    "acceptance": [
        acc({"a": 97, "b": 96}, ["3", "4", "7", "193"], "193"),
        acc({"a": 95, "b": 95}, ["5", "5", "10", "190"], "190"),
        acc({"a": 99, "b": 91}, ["1", "9", "10", "190"], "190"),
        acc({"a": 98, "b": 97}, ["2", "3", "5", "195"], "195"),
        acc({"a": 96, "b": 94}, ["4", "6", "10", "190"], "190"),
    ],
})
add({
    "id": "g2-sub-100",
    "grade": "2",
    "operation": "subtraction",
    "title": "Subtract near 100",
    "appliesWhen": "You subtract a number from 91 to 99 from a number that is at least 100.",
    "notWhen": "You subtract a small number, such as 150 − 6.",
    "steps": [
        {"n": 1, "title": "Gap under 100", "body": "See how far the number you subtract is under 100."},
        {"n": 2, "title": "Drop a hundred", "body": "Take 100 off the starting number."},
        {"n": 3, "title": "Give the gap back", "body": "Add that gap to what you have left."},
    ],
    "example": {
        "prompt": "150 − 97",
        "pieces": [
            {"text": "150", "step": 2},
            {"text": " − ", "step": 0},
            {"text": "97", "step": 1},
        ],
        "notes": [
            {"step": 1, "text": "97 is 3 under 100"},
            {"step": 2, "text": "150 − 100 = 50"},
            {"step": 3, "text": "50 + 3 = 53"},
        ],
    },
    "shortRange": "The starting number is from 100 to 130.",
    "standardRange": "The starting number is from 100 to 199.",
    "ready": True,
    "acceptance": [
        acc({"a": 150, "b": 97}, ["3", "50", "53"], "53"),
        acc({"a": 120, "b": 95}, ["5", "20", "25"], "25"),
        acc({"a": 200, "b": 99}, ["1", "100", "101"], "101"),
        acc({"a": 110, "b": 91}, ["9", "10", "19"], "19"),
        acc({"a": 180, "b": 96}, ["4", "80", "84"], "84"),
    ],
})
add({
    "id": "g2-hundred-more",
    "grade": "2",
    "operation": "addition",
    "title": "100 more",
    "appliesWhen": "You add 100 to a number from 100 to 900.",
    "notWhen": "You are adding 10, or a number that is not 100.",
    "steps": [
        {"n": 1, "title": "The hundreds", "body": "See how many hundreds the number has."},
        {"n": 2, "title": "One more hundred", "body": "The tens and ones stay the same."},
    ],
    "example": {
        "prompt": "246 + 100",
        "pieces": [
            {"text": "246", "step": 1},
            {"text": " + 100", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "2 hundreds"},
            {"step": 2, "text": "246 + 100 = 346"},
        ],
    },
    "shortRange": "Numbers from 100 to 300.",
    "standardRange": "Numbers from 100 to 900.",
    "ready": True,
    "acceptance": [
        acc({"n": 246}, ["2", "346"], "346"),
        acc({"n": 100}, ["1", "200"], "200"),
        acc({"n": 800}, ["8", "900"], "900"),
        acc({"n": 350}, ["3", "450"], "450"),
        acc({"n": 105}, ["1", "205"], "205"),
    ],
})
add({
    "id": "g2-hundred-less",
    "grade": "2",
    "operation": "subtraction",
    "title": "100 less",
    "appliesWhen": "You subtract 100 from a number from 100 to 999.",
    "notWhen": "You are subtracting 10, or a number that is not 100.",
    "steps": [
        {"n": 1, "title": "The hundreds", "body": "See how many hundreds the number has."},
        {"n": 2, "title": "One less hundred", "body": "The tens and ones stay the same."},
    ],
    "example": {
        "prompt": "346 − 100",
        "pieces": [
            {"text": "346", "step": 1},
            {"text": " − 100", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "3 hundreds"},
            {"step": 2, "text": "346 − 100 = 246"},
        ],
    },
    "shortRange": "Numbers from 100 to 199.",
    "standardRange": "Numbers from 100 to 999.",
    "ready": True,
    "acceptance": [
        acc({"n": 346}, ["3", "246"], "246"),
        acc({"n": 200}, ["2", "100"], "100"),
        acc({"n": 900}, ["9", "800"], "800"),
        acc({"n": 150}, ["1", "50"], "50"),
        acc({"n": 401}, ["4", "301"], "301"),
    ],
})
add({
    "id": "g2-times-2",
    "grade": "2",
    "operation": "multiplication",
    "title": "Times 2",
    "appliesWhen": "You multiply a number from 1 to 10 by 2.",
    "notWhen": "The number is bigger than 10. Double it in parts.",
    "steps": [
        {"n": 1, "title": "Double", "body": "Add the number to itself."},
        {"n": 2, "title": "Times 2", "body": "That double is the product."},
    ],
    "example": {
        "prompt": "6 × 2",
        "pieces": [
            {"text": "6", "step": 1},
            {"text": " × 2", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "6 + 6 = 12"},
            {"step": 2, "text": "6 × 2 = 12"},
        ],
    },
    "shortRange": "1 through 5.",
    "standardRange": "1 through 10.",
    "ready": True,
    "acceptance": [
        acc({"n": 6}, ["12", "12"], "12"),
        acc({"n": 1}, ["2", "2"], "2"),
        acc({"n": 10}, ["20", "20"], "20"),
        acc({"n": 4}, ["8", "8"], "8"),
        acc({"n": 9}, ["18", "18"], "18"),
    ],
})
add({
    "id": "g2-times-5",
    "grade": "2",
    "operation": "multiplication",
    "title": "Times 5",
    "appliesWhen": "You multiply a number from 1 to 10 by 5.",
    "notWhen": "The number is bigger than 10.",
    "steps": [
        {"n": 1, "title": "Times 10", "body": "Multiply the number by 10."},
        {"n": 2, "title": "Half", "body": "Half of that is the product."},
    ],
    "example": {
        "prompt": "6 × 5",
        "pieces": [
            {"text": "6", "step": 1},
            {"text": " × 5", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "6 × 10 = 60"},
            {"step": 2, "text": "Half of 60 is 30"},
        ],
    },
    "shortRange": "1 through 5.",
    "standardRange": "1 through 10.",
    "ready": True,
    "acceptance": [
        acc({"n": 6}, ["60", "30"], "30"),
        acc({"n": 1}, ["10", "5"], "5"),
        acc({"n": 10}, ["100", "50"], "50"),
        acc({"n": 4}, ["40", "20"], "20"),
        acc({"n": 8}, ["80", "40"], "40"),
    ],
})
add({
    "id": "g2-times-10",
    "grade": "2",
    "operation": "multiplication",
    "title": "Times 10",
    "appliesWhen": "You multiply a number from 1 to 10 by 10.",
    "notWhen": "You are multiplying by 2 or by 5.",
    "steps": [
        {"n": 1, "title": "The tens", "body": "The number tells you how many tens."},
        {"n": 2, "title": "Write the tens", "body": "That many tens is the product."},
    ],
    "example": {
        "prompt": "7 × 10",
        "pieces": [
            {"text": "7", "step": 1},
            {"text": " × 10", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "7 tens"},
            {"step": 2, "text": "7 × 10 = 70"},
        ],
    },
    "shortRange": "1 through 5.",
    "standardRange": "1 through 10.",
    "ready": True,
    "acceptance": [
        acc({"n": 7}, ["7", "70"], "70"),
        acc({"n": 1}, ["1", "10"], "10"),
        acc({"n": 10}, ["10", "100"], "100"),
        acc({"n": 3}, ["3", "30"], "30"),
        acc({"n": 9}, ["9", "90"], "90"),
    ],
})
add({
    "id": "g2-div-2",
    "grade": "2",
    "operation": "division",
    "title": "Divide by 2",
    "appliesWhen": "You divide an even number up to 20 by 2.",
    "notWhen": "The number is odd, or bigger than 20.",
    "steps": [
        {"n": 1, "title": "The double", "body": "Find the number that doubles to the total."},
        {"n": 2, "title": "Divide", "body": "That number is the quotient."},
    ],
    "example": {
        "prompt": "14 ÷ 2",
        "pieces": [
            {"text": "14", "step": 1},
            {"text": " ÷ 2", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "7 + 7 = 14"},
            {"step": 2, "text": "14 ÷ 2 = 7"},
        ],
    },
    "shortRange": "Dividends up to 10.",
    "standardRange": "Even numbers from 2 through 20.",
    "ready": True,
    "acceptance": [
        acc({"n": 7}, ["7", "7"], "7"),
        acc({"n": 1}, ["1", "1"], "1"),
        acc({"n": 10}, ["10", "10"], "10"),
        acc({"n": 4}, ["4", "4"], "4"),
        acc({"n": 6}, ["6", "6"], "6"),
    ],
})
add({
    "id": "g2-div-5",
    "grade": "2",
    "operation": "division",
    "title": "Divide by 5",
    "appliesWhen": "You divide a multiple of 5, up to 50, by 5.",
    "notWhen": "The number is not a multiple of 5, or is bigger than 50.",
    "steps": [
        {"n": 1, "title": "Double it", "body": "Double the number so you can divide by 10."},
        {"n": 2, "title": "Divide by 10", "body": "Dividing that double by 10 gives the quotient."},
    ],
    "example": {
        "prompt": "35 ÷ 5",
        "pieces": [
            {"text": "35", "step": 1},
            {"text": " ÷ 5", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Double 35 is 70"},
            {"step": 2, "text": "70 ÷ 10 = 7"},
        ],
    },
    "shortRange": "Dividends up to 25.",
    "standardRange": "Multiples of 5 from 5 through 50.",
    "ready": True,
    "acceptance": [
        acc({"n": 7}, ["70", "7"], "7"),
        acc({"n": 4}, ["40", "4"], "4"),
        acc({"n": 10}, ["100", "10"], "10"),
        acc({"n": 2}, ["20", "2"], "2"),
        acc({"n": 6}, ["60", "6"], "6"),
    ],
})
add({
    "id": "g2-div-10",
    "grade": "2",
    "operation": "division",
    "title": "Divide by 10",
    "appliesWhen": "You divide a multiple of 10, up to 100, by 10.",
    "notWhen": "The number does not end in 0.",
    "steps": [
        {"n": 1, "title": "The tens", "body": "See how many tens the number has."},
        {"n": 2, "title": "Divide", "body": "That many tens is the quotient."},
    ],
    "example": {
        "prompt": "70 ÷ 10",
        "pieces": [
            {"text": "70", "step": 1},
            {"text": " ÷ 10", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "7 tens"},
            {"step": 2, "text": "70 ÷ 10 = 7"},
        ],
    },
    "shortRange": "Dividends up to 50.",
    "standardRange": "Multiples of 10 from 10 through 100.",
    "ready": True,
    "acceptance": [
        acc({"n": 7}, ["7", "7"], "7"),
        acc({"n": 1}, ["1", "1"], "1"),
        acc({"n": 10}, ["10", "10"], "10"),
        acc({"n": 4}, ["4", "4"], "4"),
        acc({"n": 9}, ["9", "9"], "9"),
    ],
})
add({
    "id": "g3-times-3",
    "grade": "3",
    "operation": "multiplication",
    "title": "Times 3",
    "appliesWhen": "You multiply a number from 1 to 10 by 3.",
    "notWhen": "The number is bigger than 10.",
    "steps": [
        {"n": 1, "title": "Double", "body": "Multiply the number by 2."},
        {"n": 2, "title": "Add one more", "body": "Add the number once more. That is times 3."},
    ],
    "example": {
        "prompt": "7 × 3",
        "pieces": [
            {"text": "7", "step": 1},
            {"text": " × 3", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "7 × 2 = 14"},
            {"step": 2, "text": "14 + 7 = 21"},
        ],
    },
    "shortRange": "1 through 5.",
    "standardRange": "1 through 10.",
    "ready": True,
    "acceptance": [
        acc({"n": 7}, ["14", "21"], "21"),
        acc({"n": 6}, ["12", "18"], "18"),
        acc({"n": 4}, ["8", "12"], "12"),
        acc({"n": 9}, ["18", "27"], "27"),
        acc({"n": 2}, ["4", "6"], "6"),
    ],
})
add({
    "id": "g3-times-4",
    "grade": "3",
    "operation": "multiplication",
    "title": "Times 4",
    "appliesWhen": "You multiply a number from 1 to 10 by 4.",
    "notWhen": "The number is bigger than 10.",
    "steps": [
        {"n": 1, "title": "Double", "body": "Multiply the number by 2."},
        {"n": 2, "title": "Double again", "body": "Double that result. That is times 4."},
    ],
    "example": {
        "prompt": "6 × 4",
        "pieces": [
            {"text": "6", "step": 1},
            {"text": " × 4", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "6 × 2 = 12"},
            {"step": 2, "text": "12 × 2 = 24"},
        ],
    },
    "shortRange": "1 through 5.",
    "standardRange": "1 through 10.",
    "ready": True,
    "acceptance": [
        acc({"n": 6}, ["12", "24"], "24"),
        acc({"n": 3}, ["6", "12"], "12"),
        acc({"n": 8}, ["16", "32"], "32"),
        acc({"n": 5}, ["10", "20"], "20"),
        acc({"n": 9}, ["18", "36"], "36"),
    ],
})
add({
    "id": "g3-times-8",
    "grade": "3",
    "operation": "multiplication",
    "title": "Times 8",
    "appliesWhen": "You multiply a number from 1 to 10 by 8.",
    "notWhen": "The number is bigger than 10.",
    "steps": [
        {"n": 1, "title": "Times 2", "body": "Double the number."},
        {"n": 2, "title": "Times 4", "body": "Double that result."},
        {"n": 3, "title": "Times 8", "body": "Double once more."},
    ],
    "example": {
        "prompt": "6 × 8",
        "pieces": [
            {"text": "6", "step": 1},
            {"text": " × 8", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "6 × 2 = 12"},
            {"step": 2, "text": "6 × 4 = 24"},
            {"step": 3, "text": "6 × 8 = 48"},
        ],
    },
    "shortRange": "1 through 5.",
    "standardRange": "1 through 10.",
    "ready": True,
    "acceptance": [
        acc({"n": 6}, ["12", "24", "48"], "48"),
        acc({"n": 3}, ["6", "12", "24"], "24"),
        acc({"n": 7}, ["14", "28", "56"], "56"),
        acc({"n": 4}, ["8", "16", "32"], "32"),
        acc({"n": 9}, ["18", "36", "72"], "72"),
    ],
})
add({
    "id": "g3-div-4",
    "grade": "3",
    "operation": "division",
    "title": "Divide by 4",
    "appliesWhen": "You divide a multiple of 4, up to 40, by 4.",
    "notWhen": "The number is not a multiple of 4.",
    "steps": [
        {"n": 1, "title": "Half", "body": "Take half of the number."},
        {"n": 2, "title": "Half again", "body": "Take half of that. That is divide by 4."},
    ],
    "example": {
        "prompt": "24 ÷ 4",
        "pieces": [
            {"text": "24", "step": 1},
            {"text": " ÷ 4", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Half of 24 is 12"},
            {"step": 2, "text": "Half of 12 is 6"},
        ],
    },
    "shortRange": "Dividends up to 20.",
    "standardRange": "Multiples of 4 from 4 through 40.",
    "ready": True,
    "acceptance": [
        acc({"n": 6}, ["12", "6"], "6"),
        acc({"n": 8}, ["16", "8"], "8"),
        acc({"n": 3}, ["6", "3"], "3"),
        acc({"n": 5}, ["10", "5"], "5"),
        acc({"n": 9}, ["18", "9"], "9"),
    ],
})
add({
    "id": "g3-div-8",
    "grade": "3",
    "operation": "division",
    "title": "Divide by 8",
    "appliesWhen": "You divide a multiple of 8, up to 80, by 8.",
    "notWhen": "The number is not a multiple of 8.",
    "steps": [
        {"n": 1, "title": "Half", "body": "Take half of the number."},
        {"n": 2, "title": "Half again", "body": "Take half of that."},
        {"n": 3, "title": "Half once more", "body": "Take half again. That is divide by 8."},
    ],
    "example": {
        "prompt": "48 ÷ 8",
        "pieces": [
            {"text": "48", "step": 1},
            {"text": " ÷ 8", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "Half of 48 is 24"},
            {"step": 2, "text": "Half of 24 is 12"},
            {"step": 3, "text": "Half of 12 is 6"},
        ],
    },
    "shortRange": "Dividends up to 40.",
    "standardRange": "Multiples of 8 from 8 through 80.",
    "ready": True,
    "acceptance": [
        acc({"n": 6}, ["24", "12", "6"], "6"),
        acc({"n": 4}, ["16", "8", "4"], "4"),
        acc({"n": 3}, ["12", "6", "3"], "3"),
        acc({"n": 8}, ["32", "16", "8"], "8"),
        acc({"n": 7}, ["28", "14", "7"], "7"),
    ],
})
add({
    "id": "g3-div-3",
    "grade": "3",
    "operation": "division",
    "title": "Divide by 3",
    "appliesWhen": "You divide a multiple of 3 from 15 to 30 by 3.",
    "notWhen": "The number is smaller than 15. Use the times-3 fact directly.",
    "steps": [
        {"n": 1, "title": "Five groups", "body": "Five groups of 3 make 15."},
        {"n": 2, "title": "Leftover", "body": "Subtract 15 from the number."},
        {"n": 3, "title": "Groups left", "body": "Divide that leftover by 3."},
        {"n": 4, "title": "Add the groups", "body": "Add those groups to 5."},
    ],
    "example": {
        "prompt": "21 ÷ 3",
        "pieces": [
            {"text": "21", "step": 2},
            {"text": " ÷ 3", "step": 4},
        ],
        "notes": [
            {"step": 1, "text": "5 × 3 = 15"},
            {"step": 2, "text": "21 − 15 = 6"},
            {"step": 3, "text": "6 ÷ 3 = 2"},
            {"step": 4, "text": "5 + 2 = 7"},
        ],
    },
    "shortRange": "Quotients 5 through 7.",
    "standardRange": "Quotients 5 through 10.",
    "ready": True,
    "acceptance": [
        acc({"n": 7}, ["15", "6", "2", "7"], "7"),
        acc({"n": 6}, ["15", "3", "1", "6"], "6"),
        acc({"n": 8}, ["15", "9", "3", "8"], "8"),
        acc({"n": 9}, ["15", "12", "4", "9"], "9"),
        acc({"n": 10}, ["15", "15", "5", "10"], "10"),
    ],
})
add({
    "id": "g3-break-apart",
    "grade": "3",
    "operation": "multiplication",
    "title": "Break a factor",
    "appliesWhen": "One factor is 6, 7, 8, or 9. Split that factor into 5 and the rest.",
    "notWhen": "Both factors are 5 or smaller. Multiply those directly.",
    "steps": [
        {"n": 1, "title": "Times 5", "body": "Multiply the other factor by 5."},
        {"n": 2, "title": "Times the rest", "body": "Multiply the other factor by what is left after 5."},
        {"n": 3, "title": "Add", "body": "Add the two products."},
    ],
    "example": {
        "prompt": "6 × 7",
        "pieces": [
            {"text": "6", "step": 1},
            {"text": " × 7", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "6 × 5 = 30"},
            {"step": 2, "text": "6 × 2 = 12"},
            {"step": 3, "text": "30 + 12 = 42"},
        ],
    },
    "shortRange": "The split factor is 6 or 7.",
    "standardRange": "The split factor is 6 through 9.",
    "ready": True,
    "acceptance": [
        acc({"a": 6, "b": 7}, ["30", "12", "42"], "42"),
        acc({"a": 7, "b": 6}, ["35", "7", "42"], "42"),
        acc({"a": 8, "b": 6}, ["40", "8", "48"], "48"),
        acc({"a": 9, "b": 7}, ["45", "18", "63"], "63"),
        acc({"a": 4, "b": 8}, ["20", "12", "32"], "32"),
    ],
})
add({
    "id": "g3-times-tens",
    "grade": "3",
    "operation": "multiplication",
    "title": "Times a ten",
    "appliesWhen": "You multiply a one-digit number by 20, 30, 40, 50, 60, 70, 80, or 90.",
    "notWhen": "You are multiplying by 10 itself. Put a zero on the digit.",
    "steps": [
        {"n": 1, "title": "The basic fact", "body": "Multiply the one-digit numbers."},
        {"n": 2, "title": "Tens", "body": "That product tells you how many tens."},
    ],
    "example": {
        "prompt": "9 × 80",
        "pieces": [
            {"text": "9", "step": 1},
            {"text": " × 80", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "9 × 8 = 72"},
            {"step": 2, "text": "72 tens is 720"},
        ],
    },
    "shortRange": "Tens from 2 through 5.",
    "standardRange": "Tens from 2 through 9.",
    "ready": True,
    "acceptance": [
        acc({"d": 9, "t": 8}, ["72", "720"], "720"),
        acc({"d": 4, "t": 3}, ["12", "120"], "120"),
        acc({"d": 6, "t": 5}, ["30", "300"], "300"),
        acc({"d": 2, "t": 4}, ["8", "80"], "80"),
        acc({"d": 7, "t": 6}, ["42", "420"], "420"),
    ],
})
add({
    "id": "g3-teen-times",
    "grade": "3",
    "operation": "multiplication",
    "title": "Teens times a digit",
    "appliesWhen": "You multiply a number from 11 to 19 by 2, 3, 4, or 5.",
    "notWhen": "The two-digit number is 20 or more.",
    "steps": [
        {"n": 1, "title": "Tens", "body": "Multiply 10 by the one-digit factor."},
        {"n": 2, "title": "Ones", "body": "Multiply the ones by that factor."},
        {"n": 3, "title": "Add", "body": "Add the two products."},
    ],
    "example": {
        "prompt": "14 × 3",
        "pieces": [
            {"text": "14", "step": 1},
            {"text": " × 3", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "10 × 3 = 30"},
            {"step": 2, "text": "4 × 3 = 12"},
            {"step": 3, "text": "30 + 12 = 42"},
        ],
    },
    "shortRange": "11 through 15, times 2 or 3.",
    "standardRange": "11 through 19, times 2 through 5.",
    "ready": True,
    "acceptance": [
        acc({"n": 14, "f": 3}, ["30", "12", "42"], "42"),
        acc({"n": 12, "f": 4}, ["40", "8", "48"], "48"),
        acc({"n": 13, "f": 3}, ["30", "9", "39"], "39"),
        acc({"n": 15, "f": 2}, ["20", "10", "30"], "30"),
        acc({"n": 16, "f": 5}, ["50", "30", "80"], "80"),
    ],
})
add({
    "id": "g3-plus-hundreds",
    "grade": "3",
    "operation": "addition",
    "title": "Add hundreds",
    "appliesWhen": "You add 100, 200, 300, or more to a three-digit number.",
    "notWhen": "You are adding tens or ones.",
    "steps": [
        {"n": 1, "title": "Add the hundreds", "body": "Add the hundreds. Tens and ones stay put."},
        {"n": 2, "title": "Write it", "body": "Put the tens and ones back."},
    ],
    "example": {
        "prompt": "246 + 300",
        "pieces": [
            {"text": "246", "step": 1},
            {"text": " + 300", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "2 + 3 = 5"},
            {"step": 2, "text": "246 + 300 = 546"},
        ],
    },
    "shortRange": "Adding 100 or 200.",
    "standardRange": "The total stays under 1000.",
    "ready": True,
    "acceptance": [
        acc({"n": 246, "h": 3}, ["5", "546"], "546"),
        acc({"n": 105, "h": 2}, ["3", "305"], "305"),
        acc({"n": 480, "h": 4}, ["8", "880"], "880"),
        acc({"n": 320, "h": 1}, ["4", "420"], "420"),
        acc({"n": 150, "h": 5}, ["6", "650"], "650"),
    ],
})
add({
    "id": "g3-minus-hundreds",
    "grade": "3",
    "operation": "subtraction",
    "title": "Subtract hundreds",
    "appliesWhen": "You subtract whole hundreds from a three-digit number.",
    "notWhen": "You are subtracting tens or ones.",
    "steps": [
        {"n": 1, "title": "Subtract the hundreds", "body": "Subtract the hundreds. Tens and ones stay put."},
        {"n": 2, "title": "Write it", "body": "Put the tens and ones back."},
    ],
    "example": {
        "prompt": "546 − 200",
        "pieces": [
            {"text": "546", "step": 1},
            {"text": " − 200", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "5 − 2 = 3"},
            {"step": 2, "text": "546 − 200 = 346"},
        ],
    },
    "shortRange": "Subtracting 100 or 200.",
    "standardRange": "Three-digit numbers, taking away whole hundreds.",
    "ready": True,
    "acceptance": [
        acc({"n": 546, "h": 2}, ["3", "346"], "346"),
        acc({"n": 800, "h": 3}, ["5", "500"], "500"),
        acc({"n": 250, "h": 1}, ["1", "150"], "150"),
        acc({"n": 900, "h": 4}, ["5", "500"], "500"),
        acc({"n": 430, "h": 2}, ["2", "230"], "230"),
    ],
})
add({
    "id": "g3-plus-ones",
    "grade": "3",
    "operation": "addition",
    "title": "Add ones to hundreds",
    "appliesWhen": "You add a one-digit number to a three-digit number and cross the next ten.",
    "notWhen": "The ones do not cross the next ten.",
    "steps": [
        {"n": 1, "title": "Reach the ten", "body": "See how many are needed to reach the next ten."},
        {"n": 2, "title": "Leftover", "body": "Take that many away from the one-digit number."},
        {"n": 3, "title": "Add the leftover", "body": "Add what remains to the ten you landed on."},
    ],
    "example": {
        "prompt": "348 + 6",
        "pieces": [
            {"text": "348", "step": 1},
            {"text": " + 6", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "348 needs 2"},
            {"step": 2, "text": "6 leaves 4"},
            {"step": 3, "text": "350 + 4 = 354"},
        ],
    },
    "shortRange": "The ones digit is 5 through 8.",
    "standardRange": "Three-digit numbers, crossing the next ten.",
    "ready": True,
    "acceptance": [
        acc({"n": 348, "b": 6}, ["2", "4", "354"], "354"),
        acc({"n": 257, "b": 6}, ["3", "3", "263"], "263"),
        acc({"n": 409, "b": 3}, ["1", "2", "412"], "412"),
        acc({"n": 135, "b": 8}, ["5", "3", "143"], "143"),
        acc({"n": 482, "b": 9}, ["8", "1", "491"], "491"),
    ],
})
add({
    "id": "g3-round-10",
    "grade": "3",
    "operation": "addition",
    "title": "Round to 10",
    "appliesWhen": "You round a two-digit number to the nearest ten. 5 or more rounds up.",
    "notWhen": "The number already ends in 0.",
    "steps": [
        {"n": 1, "title": "The ones", "body": "Look at the ones digit."},
        {"n": 2, "title": "Round", "body": "5 or more rounds up. 4 or less stays down."},
    ],
    "example": {
        "prompt": "round 47 to 10",
        "pieces": [
            {"text": "47", "step": 1},
            {"text": " → 50", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Ones digit is 7"},
            {"step": 2, "text": "7 rounds up to 50"},
        ],
    },
    "shortRange": "Numbers from 21 to 50.",
    "standardRange": "Two-digit numbers that do not end in 0.",
    "ready": True,
    "acceptance": [
        acc({"n": 47}, ["7", "50"], "50"),
        acc({"n": 64}, ["4", "60"], "60"),
        acc({"n": 65}, ["5", "70"], "70"),
        acc({"n": 32}, ["2", "30"], "30"),
        acc({"n": 98}, ["8", "100"], "100"),
    ],
})
add({
    "id": "g3-round-100",
    "grade": "3",
    "operation": "addition",
    "title": "Round to 100",
    "appliesWhen": "You round a three-digit number to the nearest hundred. 50 or more rounds up.",
    "notWhen": "The number already ends in 00.",
    "steps": [
        {"n": 1, "title": "The last two digits", "body": "Look at the tens and ones."},
        {"n": 2, "title": "Round", "body": "50 or more rounds up. 49 or less stays down."},
    ],
    "example": {
        "prompt": "round 260 to 100",
        "pieces": [
            {"text": "260", "step": 1},
            {"text": " → 300", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Last two digits are 60"},
            {"step": 2, "text": "60 rounds up to 300"},
        ],
    },
    "shortRange": "Numbers from 100 to 300.",
    "standardRange": "Three-digit numbers that do not end in 00.",
    "ready": True,
    "acceptance": [
        acc({"n": 240}, ["40", "200"], "200"),
        acc({"n": 260}, ["60", "300"], "300"),
        acc({"n": 350}, ["50", "400"], "400"),
        acc({"n": 149}, ["49", "100"], "100"),
        acc({"n": 870}, ["70", "900"], "900"),
    ],
})
add({
    "id": "g3-times-5",
    "grade": "3",
    "operation": "multiplication",
    "title": "Multiply by 5",
    "appliesWhen": "You multiply a whole number by 5.",
    "notWhen": "You multiply by 10 or by 50. Those are different moves.",
    "steps": [
        {"n": 1, "title": "Times 10", "body": "Multiply the number by 10."},
        {"n": 2, "title": "Half", "body": "Take half of that. The half is the product."},
    ],
    "example": {
        "prompt": "48 × 5",
        "pieces": [
            {"text": "48", "step": 1},
            {"text": " × 5", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "48 × 10 = 480"},
            {"step": 2, "text": "Half of 480 is 240"},
        ],
    },
    "shortRange": "The number is from 10 to 40.",
    "standardRange": "The number is from 12 to 99.",
    "ready": True,
    "acceptance": [
        acc({"n": 48}, ["480", "240"], "240"),
        acc({"n": 16}, ["160", "80"], "80"),
        acc({"n": 25}, ["250", "125"], "125"),
        acc({"n": 70}, ["700", "350"], "350"),
        acc({"n": 13}, ["130", "65"], "65"),
    ],
})
add({
    "id": "g3-times-11",
    "grade": "3",
    "operation": "multiplication",
    "title": "Multiply by 11",
    "appliesWhen": "You multiply a two-digit number by 11 and the digits add to less than 10.",
    "notWhen": "The digits add to 10 or more, such as 48 × 11. That product needs a carry.",
    "steps": [
        {"n": 1, "title": "Add the digits", "body": "Add the tens digit and the ones digit."},
        {"n": 2, "title": "Place the sum", "body": "Write the tens digit, the sum, then the ones digit."},
    ],
    "example": {
        "prompt": "35 × 11",
        "pieces": [
            {"text": "3", "step": 1},
            {"text": "5", "step": 1},
            {"text": " × 11", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "3 + 5 = 8"},
            {"step": 2, "text": "The product is 385"},
        ],
    },
    "shortRange": "The tens digit is 1, 2, or 3.",
    "standardRange": "Any two-digit number whose digits add to less than 10.",
    "ready": True,
    "acceptance": [
        acc({"n": 35}, ["8", "385"], "385"),
        acc({"n": 24}, ["6", "264"], "264"),
        acc({"n": 18}, ["9", "198"], "198"),
        acc({"n": 42}, ["6", "462"], "462"),
        acc({"n": 63}, ["9", "693"], "693"),
    ],
})
add({
    "id": "g3-div-5",
    "grade": "3",
    "operation": "division",
    "title": "Divide by 5",
    "appliesWhen": "You divide a whole number by 5.",
    "notWhen": "You divide by 10 or by 2. Use those facts directly.",
    "steps": [
        {"n": 1, "title": "Double", "body": "Multiply the number by 2."},
        {"n": 2, "title": "Move the decimal", "body": "Divide that double by 10."},
    ],
    "example": {
        "prompt": "35 ÷ 5",
        "pieces": [
            {"text": "35", "step": 1},
            {"text": " ÷ 5", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "35 × 2 = 70"},
            {"step": 2, "text": "70 ÷ 10 = 7"},
        ],
    },
    "shortRange": "Multiples of 5.",
    "standardRange": "Whole numbers from 10 to 99. Some answers use one decimal place.",
    "ready": True,
    "acceptance": [
        acc({"n": 35}, ["70", "7"], "7"),
        acc({"n": 40}, ["80", "8"], "8"),
        acc({"n": 48}, ["96", "9.6"], "9.6"),
        acc({"n": 15}, ["30", "3"], "3"),
        acc({"n": 27}, ["54", "5.4"], "5.4"),
    ],
})
add({
    "id": "g4-times-9",
    "grade": "4",
    "operation": "multiplication",
    "title": "Times 9",
    "appliesWhen": "You multiply a number from 2 to 12 by 9.",
    "notWhen": "The number is bigger than 12.",
    "steps": [
        {"n": 1, "title": "Times 10", "body": "Multiply the number by 10."},
        {"n": 2, "title": "Subtract one group", "body": "Subtract the number once. That is times 9."},
    ],
    "example": {
        "prompt": "7 × 9",
        "pieces": [
            {"text": "7", "step": 1},
            {"text": " × 9", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "7 × 10 = 70"},
            {"step": 2, "text": "70 − 7 = 63"},
        ],
    },
    "shortRange": "2 through 6.",
    "standardRange": "2 through 12.",
    "ready": True,
    "acceptance": [
        acc({"n": 7}, ["70", "63"], "63"),
        acc({"n": 12}, ["120", "108"], "108"),
        acc({"n": 6}, ["60", "54"], "54"),
        acc({"n": 8}, ["80", "72"], "72"),
        acc({"n": 11}, ["110", "99"], "99"),
    ],
})
add({
    "id": "g4-times-12",
    "grade": "4",
    "operation": "multiplication",
    "title": "Times 12",
    "appliesWhen": "You multiply a number from 2 to 12 by 12.",
    "notWhen": "The number is bigger than 12.",
    "steps": [
        {"n": 1, "title": "Times 10", "body": "Multiply the number by 10."},
        {"n": 2, "title": "Times 2", "body": "Double the number."},
        {"n": 3, "title": "Add", "body": "Add the two products."},
    ],
    "example": {
        "prompt": "7 × 12",
        "pieces": [
            {"text": "7", "step": 1},
            {"text": " × 12", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "7 × 10 = 70"},
            {"step": 2, "text": "7 × 2 = 14"},
            {"step": 3, "text": "70 + 14 = 84"},
        ],
    },
    "shortRange": "2 through 6.",
    "standardRange": "2 through 12.",
    "ready": True,
    "acceptance": [
        acc({"n": 7}, ["70", "14", "84"], "84"),
        acc({"n": 12}, ["120", "24", "144"], "144"),
        acc({"n": 5}, ["50", "10", "60"], "60"),
        acc({"n": 9}, ["90", "18", "108"], "108"),
        acc({"n": 6}, ["60", "12", "72"], "72"),
    ],
})
add({
    "id": "g4-by-digit",
    "grade": "4",
    "operation": "multiplication",
    "title": "Two digits times one",
    "appliesWhen": "You multiply a number from 21 to 99 by one digit.",
    "notWhen": "The two-digit number is a teen. Split 10 and the ones for those.",
    "steps": [
        {"n": 1, "title": "Tens", "body": "Multiply the tens by the one-digit factor."},
        {"n": 2, "title": "Ones", "body": "Multiply the ones by that factor."},
        {"n": 3, "title": "Add", "body": "Add the two products."},
    ],
    "example": {
        "prompt": "26 × 4",
        "pieces": [
            {"text": "26", "step": 1},
            {"text": " × 4", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "20 × 4 = 80"},
            {"step": 2, "text": "6 × 4 = 24"},
            {"step": 3, "text": "80 + 24 = 104"},
        ],
    },
    "shortRange": "Tens digit 2 through 4, factor 2 through 4.",
    "standardRange": "21 through 99, times 2 through 9.",
    "ready": True,
    "acceptance": [
        acc({"n": 26, "f": 4}, ["80", "24", "104"], "104"),
        acc({"n": 34, "f": 6}, ["180", "24", "204"], "204"),
        acc({"n": 47, "f": 3}, ["120", "21", "141"], "141"),
        acc({"n": 52, "f": 8}, ["400", "16", "416"], "416"),
        acc({"n": 31, "f": 9}, ["270", "9", "279"], "279"),
    ],
})
add({
    "id": "g4-three-by-digit",
    "grade": "4",
    "operation": "multiplication",
    "title": "Three digits times one",
    "appliesWhen": "You multiply a three-digit number by one digit.",
    "notWhen": "The number has four digits. Use the written method for those.",
    "steps": [
        {"n": 1, "title": "Hundreds", "body": "Multiply the hundreds by the one-digit factor."},
        {"n": 2, "title": "Tens", "body": "Multiply the tens by that factor."},
        {"n": 3, "title": "Ones", "body": "Multiply the ones by that factor."},
        {"n": 4, "title": "Add", "body": "Add the three products."},
    ],
    "example": {
        "prompt": "123 × 4",
        "pieces": [
            {"text": "123", "step": 1},
            {"text": " × 4", "step": 4},
        ],
        "notes": [
            {"step": 1, "text": "100 × 4 = 400"},
            {"step": 2, "text": "20 × 4 = 80"},
            {"step": 3, "text": "3 × 4 = 12"},
            {"step": 4, "text": "400 + 80 + 12 = 492"},
        ],
    },
    "shortRange": "Hundreds 1 through 3, factor 2 or 3.",
    "standardRange": "Three-digit numbers, times 2 through 6.",
    "ready": True,
    "acceptance": [
        acc({"n": 123, "f": 4}, ["400", "80", "12", "492"], "492"),
        acc({"n": 214, "f": 3}, ["600", "30", "12", "642"], "642"),
        acc({"n": 132, "f": 5}, ["500", "150", "10", "660"], "660"),
        acc({"n": 241, "f": 4}, ["800", "160", "4", "964"], "964"),
        acc({"n": 112, "f": 6}, ["600", "60", "12", "672"], "672"),
    ],
})
add({
    "id": "g4-two-by-two",
    "grade": "4",
    "operation": "multiplication",
    "title": "Two digits times two",
    "appliesWhen": "You multiply a two-digit number by a number from 12 to 19.",
    "notWhen": "The ones digits add to 10 and the tens digits match. Use that shortcut instead.",
    "steps": [
        {"n": 1, "title": "Times the ten", "body": "Multiply by 10 first."},
        {"n": 2, "title": "Times the ones", "body": "Multiply by the ones digit."},
        {"n": 3, "title": "Add", "body": "Add the two products."},
    ],
    "example": {
        "prompt": "24 × 13",
        "pieces": [
            {"text": "24", "step": 1},
            {"text": " × 13", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "24 × 10 = 240"},
            {"step": 2, "text": "24 × 3 = 72"},
            {"step": 3, "text": "240 + 72 = 312"},
        ],
    },
    "shortRange": "12 through 20, times 12 through 14.",
    "standardRange": "12 through 50, times 12 through 19.",
    "ready": True,
    "acceptance": [
        acc({"a": 24, "b": 13}, ["240", "72", "312"], "312"),
        acc({"a": 15, "b": 12}, ["150", "30", "180"], "180"),
        acc({"a": 21, "b": 14}, ["210", "84", "294"], "294"),
        acc({"a": 25, "b": 12}, ["250", "50", "300"], "300"),
        acc({"a": 18, "b": 13}, ["180", "54", "234"], "234"),
    ],
})
add({
    "id": "g4-three-factors",
    "grade": "4",
    "operation": "multiplication",
    "title": "Three factors",
    "appliesWhen": "You multiply three one-digit numbers. Multiply a friendly pair first.",
    "notWhen": "One of the numbers has two digits.",
    "steps": [
        {"n": 1, "title": "First pair", "body": "Multiply the first two numbers."},
        {"n": 2, "title": "Times the last", "body": "Multiply that product by the third number."},
    ],
    "example": {
        "prompt": "2 × 5 × 7",
        "pieces": [
            {"text": "2 × 5", "step": 1},
            {"text": " × 7", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "2 × 5 = 10"},
            {"step": 2, "text": "10 × 7 = 70"},
        ],
    },
    "shortRange": "A pair that makes 10.",
    "standardRange": "Three factors from 2 through 9.",
    "ready": True,
    "acceptance": [
        acc({"a": 2, "b": 5, "c": 7}, ["10", "70"], "70"),
        acc({"a": 4, "b": 5, "c": 3}, ["20", "60"], "60"),
        acc({"a": 2, "b": 6, "c": 4}, ["12", "48"], "48"),
        acc({"a": 3, "b": 3, "c": 5}, ["9", "45"], "45"),
        acc({"a": 5, "b": 6, "c": 2}, ["30", "60"], "60"),
    ],
})
add({
    "id": "g4-times-100",
    "grade": "4",
    "operation": "multiplication",
    "title": "Times 100",
    "appliesWhen": "You multiply a two-digit number by 100.",
    "notWhen": "You are multiplying by 10 only.",
    "steps": [
        {"n": 1, "title": "Times 10", "body": "Multiply by 10."},
        {"n": 2, "title": "Times 10 again", "body": "Multiply that by 10. That is times 100."},
    ],
    "example": {
        "prompt": "46 × 100",
        "pieces": [
            {"text": "46", "step": 1},
            {"text": " × 100", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "46 × 10 = 460"},
            {"step": 2, "text": "460 × 10 = 4600"},
        ],
    },
    "shortRange": "10 through 40.",
    "standardRange": "10 through 99.",
    "ready": True,
    "acceptance": [
        acc({"n": 46}, ["460", "4600"], "4600"),
        acc({"n": 12}, ["120", "1200"], "1200"),
        acc({"n": 80}, ["800", "8000"], "8000"),
        acc({"n": 35}, ["350", "3500"], "3500"),
        acc({"n": 25}, ["250", "2500"], "2500"),
    ],
})
add({
    "id": "g4-div-10",
    "grade": "4",
    "operation": "division",
    "title": "Divide by 10",
    "appliesWhen": "You divide a two-digit number by 10. The ones become tenths.",
    "notWhen": "The number already ends in 0. The answer is then a whole number of tens.",
    "steps": [
        {"n": 1, "title": "Whole tens", "body": "See how many whole tens are in the number."},
        {"n": 2, "title": "Tenths", "body": "The leftover ones become tenths."},
    ],
    "example": {
        "prompt": "46 ÷ 10",
        "pieces": [
            {"text": "46", "step": 1},
            {"text": " ÷ 10", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "4 whole tens"},
            {"step": 2, "text": "46 ÷ 10 = 4.6"},
        ],
    },
    "shortRange": "11 through 50.",
    "standardRange": "Two-digit numbers that do not end in 0.",
    "ready": True,
    "acceptance": [
        acc({"n": 46}, ["4", "4.6"], "4.6"),
        acc({"n": 73}, ["7", "7.3"], "7.3"),
        acc({"n": 28}, ["2", "2.8"], "2.8"),
        acc({"n": 15}, ["1", "1.5"], "1.5"),
        acc({"n": 91}, ["9", "9.1"], "9.1"),
    ],
})
add({
    "id": "g4-div-100",
    "grade": "4",
    "operation": "division",
    "title": "Divide by 100",
    "appliesWhen": "You divide a one- or two-digit number by 100.",
    "notWhen": "You are dividing by 10 only.",
    "steps": [
        {"n": 1, "title": "Divide by 10", "body": "Divide by 10 first."},
        {"n": 2, "title": "Divide by 10 again", "body": "Divide that by 10. That is divide by 100."},
    ],
    "example": {
        "prompt": "36 ÷ 100",
        "pieces": [
            {"text": "36", "step": 1},
            {"text": " ÷ 100", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "36 ÷ 10 = 3.6"},
            {"step": 2, "text": "3.6 ÷ 10 = 0.36"},
        ],
    },
    "shortRange": "1 through 20.",
    "standardRange": "1 through 99.",
    "ready": True,
    "acceptance": [
        acc({"n": 36}, ["3.6", "0.36"], "0.36"),
        acc({"n": 50}, ["5", "0.5"], "0.5"),
        acc({"n": 8}, ["0.8", "0.08"], "0.08"),
        acc({"n": 75}, ["7.5", "0.75"], "0.75"),
        acc({"n": 4}, ["0.4", "0.04"], "0.04"),
    ],
})
add({
    "id": "g4-div-digit",
    "grade": "4",
    "operation": "division",
    "title": "Split a division",
    "appliesWhen": "The tens digit and the ones digit are each divisible by the divisor.",
    "notWhen": "Either digit leaves a remainder. Chunk the number a different way.",
    "steps": [
        {"n": 1, "title": "Tens", "body": "Divide the tens by the divisor."},
        {"n": 2, "title": "Ones", "body": "Divide the ones by the divisor."},
        {"n": 3, "title": "Add", "body": "Add the two quotients."},
    ],
    "example": {
        "prompt": "84 ÷ 4",
        "pieces": [
            {"text": "84", "step": 1},
            {"text": " ÷ 4", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "80 ÷ 4 = 20"},
            {"step": 2, "text": "4 ÷ 4 = 1"},
            {"step": 3, "text": "20 + 1 = 21"},
        ],
    },
    "shortRange": "Divisors 2 or 3.",
    "standardRange": "Divisors 2, 3, or 4, with both digits divisible.",
    "ready": True,
    "acceptance": [
        acc({"n": 84, "d": 4}, ["20", "1", "21"], "21"),
        acc({"n": 96, "d": 3}, ["30", "2", "32"], "32"),
        acc({"n": 48, "d": 4}, ["10", "2", "12"], "12"),
        acc({"n": 63, "d": 3}, ["20", "1", "21"], "21"),
        acc({"n": 88, "d": 2}, ["40", "4", "44"], "44"),
    ],
})
add({
    "id": "g4-plus-1000",
    "grade": "4",
    "operation": "addition",
    "title": "Add thousands",
    "appliesWhen": "You add 1000, 2000, 3000, or more to a four-digit number.",
    "notWhen": "You are adding hundreds, tens, or ones.",
    "steps": [
        {"n": 1, "title": "Add the thousands", "body": "Add the thousands. The other digits stay put."},
        {"n": 2, "title": "Write it", "body": "Put the other digits back."},
    ],
    "example": {
        "prompt": "2468 + 3000",
        "pieces": [
            {"text": "2468", "step": 1},
            {"text": " + 3000", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "2 + 3 = 5"},
            {"step": 2, "text": "2468 + 3000 = 5468"},
        ],
    },
    "shortRange": "Adding 1000 or 2000.",
    "standardRange": "The total stays under 10000.",
    "ready": True,
    "acceptance": [
        acc({"n": 2468, "t": 3}, ["5", "5468"], "5468"),
        acc({"n": 1050, "t": 2}, ["3", "3050"], "3050"),
        acc({"n": 4800, "t": 4}, ["8", "8800"], "8800"),
        acc({"n": 3200, "t": 1}, ["4", "4200"], "4200"),
        acc({"n": 1500, "t": 5}, ["6", "6500"], "6500"),
    ],
})
add({
    "id": "g4-minus-1000",
    "grade": "4",
    "operation": "subtraction",
    "title": "Subtract thousands",
    "appliesWhen": "You subtract whole thousands from a four-digit number.",
    "notWhen": "You are subtracting hundreds, tens, or ones.",
    "steps": [
        {"n": 1, "title": "Subtract the thousands", "body": "Subtract the thousands. The other digits stay put."},
        {"n": 2, "title": "Write it", "body": "Put the other digits back."},
    ],
    "example": {
        "prompt": "5468 − 2000",
        "pieces": [
            {"text": "5468", "step": 1},
            {"text": " − 2000", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "5 − 2 = 3"},
            {"step": 2, "text": "5468 − 2000 = 3468"},
        ],
    },
    "shortRange": "Subtracting 1000 or 2000.",
    "standardRange": "Four-digit numbers, taking away whole thousands.",
    "ready": True,
    "acceptance": [
        acc({"n": 5468, "t": 2}, ["3", "3468"], "3468"),
        acc({"n": 8000, "t": 3}, ["5", "5000"], "5000"),
        acc({"n": 2500, "t": 1}, ["1", "1500"], "1500"),
        acc({"n": 9000, "t": 4}, ["5", "5000"], "5000"),
        acc({"n": 4300, "t": 2}, ["2", "2300"], "2300"),
    ],
})
add({
    "id": "g4-round-1000",
    "grade": "4",
    "operation": "addition",
    "title": "Round to 1000",
    "appliesWhen": "You round a four-digit number to the nearest thousand. 500 or more rounds up.",
    "notWhen": "The number already ends in 000.",
    "steps": [
        {"n": 1, "title": "The last three digits", "body": "Look at the hundreds, tens, and ones."},
        {"n": 2, "title": "Round", "body": "500 or more rounds up. 499 or less stays down."},
    ],
    "example": {
        "prompt": "round 3500 to 1000",
        "pieces": [
            {"text": "3500", "step": 1},
            {"text": " → 4000", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Last three digits are 500"},
            {"step": 2, "text": "500 rounds up to 4000"},
        ],
    },
    "shortRange": "Numbers from 1000 to 4000.",
    "standardRange": "Four-digit numbers that do not end in 000.",
    "ready": True,
    "acceptance": [
        acc({"n": 2460}, ["460", "2000"], "2000"),
        acc({"n": 3500}, ["500", "4000"], "4000"),
        acc({"n": 1499}, ["499", "1000"], "1000"),
        acc({"n": 8600}, ["600", "9000"], "9000"),
        acc({"n": 2750}, ["750", "3000"], "3000"),
    ],
})
add({
    "id": "g4-round-100",
    "grade": "4",
    "operation": "addition",
    "title": "Round thousands to 100",
    "appliesWhen": "You round a four-digit number to the nearest hundred. 50 or more rounds up.",
    "notWhen": "The number already ends in 00.",
    "steps": [
        {"n": 1, "title": "The last two digits", "body": "Look at the tens and ones."},
        {"n": 2, "title": "Round", "body": "50 or more rounds up. 49 or less stays down."},
    ],
    "example": {
        "prompt": "round 2460 to 100",
        "pieces": [
            {"text": "2460", "step": 1},
            {"text": " → 2500", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Last two digits are 60"},
            {"step": 2, "text": "60 rounds up to 2500"},
        ],
    },
    "shortRange": "Numbers from 1000 to 3000.",
    "standardRange": "Four-digit numbers that do not end in 00.",
    "ready": True,
    "acceptance": [
        acc({"n": 2460}, ["60", "2500"], "2500"),
        acc({"n": 2430}, ["30", "2400"], "2400"),
        acc({"n": 2550}, ["50", "2600"], "2600"),
        acc({"n": 1090}, ["90", "1100"], "1100"),
        acc({"n": 3710}, ["10", "3700"], "3700"),
    ],
})
add({
    "id": "g4-times-11-carry",
    "grade": "4",
    "operation": "multiplication",
    "title": "Multiply by 11 with a carry",
    "appliesWhen": "You multiply a two-digit number by 11 and the digits add to 10 or more.",
    "notWhen": "The digits add to less than 10. Those products do not carry.",
    "steps": [
        {"n": 1, "title": "Add the digits", "body": "Add the tens digit and the ones digit."},
        {"n": 2, "title": "Middle digit", "body": "Keep the ones digit of that sum. The tens digit is a carry."},
        {"n": 3, "title": "Build the product", "body": "Add the carry to the first digit, then write the middle and last digits."},
    ],
    "example": {
        "prompt": "48 × 11",
        "pieces": [
            {"text": "4", "step": 1},
            {"text": "8", "step": 1},
            {"text": " × 11", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "4 + 8 = 12"},
            {"step": 2, "text": "The middle digit is 2"},
            {"step": 3, "text": "The product is 528"},
        ],
    },
    "shortRange": "The tens digit is 2, 3, or 4.",
    "standardRange": "Any two-digit number whose digits add to 10 or more.",
    "ready": True,
    "acceptance": [
        acc({"n": 48}, ["12", "2", "528"], "528"),
        acc({"n": 76}, ["13", "3", "836"], "836"),
        acc({"n": 59}, ["14", "4", "649"], "649"),
        acc({"n": 37}, ["10", "0", "407"], "407"),
        acc({"n": 85}, ["13", "3", "935"], "935"),
    ],
})
add({
    "id": "g4-complements",
    "grade": "4",
    "operation": "multiplication",
    "title": "Ends that add to 10",
    "appliesWhen": "Two two-digit numbers share a tens digit, and the ones digits add to 10.",
    "notWhen": "The ones digits do not add to 10, such as 26 × 23.",
    "steps": [
        {"n": 1, "title": "Check the ones", "body": "Add the ones digits. They should make 10."},
        {"n": 2, "title": "Front part", "body": "Multiply the tens digit by the next whole number."},
        {"n": 3, "title": "Back part", "body": "Multiply the ones digits. If the product is one digit, the tens place is 0."},
        {"n": 4, "title": "Join", "body": "Write the front part, then the back part as two digits."},
    ],
    "example": {
        "prompt": "26 × 24",
        "pieces": [
            {"text": "2", "step": 2},
            {"text": "6", "step": 3},
            {"text": " × ", "step": 0},
            {"text": "2", "step": 2},
            {"text": "4", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "6 + 4 = 10"},
            {"step": 2, "text": "2 × 3 = 6"},
            {"step": 3, "text": "6 × 4 = 24"},
            {"step": 4, "text": "The product is 624"},
        ],
    },
    "shortRange": "The tens digit is 1, 2, or 3.",
    "standardRange": "The tens digit is from 1 to 9.",
    "ready": True,
    "acceptance": [
        acc({"t": 2, "x": 6, "y": 4}, ["10", "6", "24", "624"], "624"),
        acc({"t": 3, "x": 5, "y": 5}, ["10", "12", "25", "1225"], "1225"),
        acc({"t": 4, "x": 2, "y": 8}, ["10", "20", "16", "2016"], "2016"),
        acc({"t": 1, "x": 3, "y": 7}, ["10", "2", "21", "221"], "221"),
        acc({"t": 8, "x": 1, "y": 9}, ["10", "72", "9", "7209"], "7209"),
    ],
})
add({
    "id": "g4-square-5",
    "grade": "4",
    "operation": "multiplication",
    "title": "Squares ending in 5",
    "appliesWhen": "You square a two-digit number that ends in 5.",
    "notWhen": "The number does not end in 5, such as 40² or 46².",
    "steps": [
        {"n": 1, "title": "Front part", "body": "Multiply the tens digit by the next whole number."},
        {"n": 2, "title": "Attach 25", "body": "Write that product in front of 25."},
    ],
    "example": {
        "prompt": "45²",
        "pieces": [
            {"text": "4", "step": 1},
            {"text": "5²", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "4 × 5 = 20"},
            {"step": 2, "text": "20 followed by 25 is 2025"},
        ],
    },
    "shortRange": "15, 25, 35, and 45.",
    "standardRange": "Every two-digit number that ends in 5.",
    "ready": True,
    "acceptance": [
        acc({"t": 4}, ["20", "2025"], "2025"),
        acc({"t": 1}, ["2", "225"], "225"),
        acc({"t": 2}, ["6", "625"], "625"),
        acc({"t": 8}, ["72", "7225"], "7225"),
        acc({"t": 9}, ["90", "9025"], "9025"),
    ],
})
add({
    "id": "g4-div-25",
    "grade": "4",
    "operation": "division",
    "title": "Divide by 25",
    "appliesWhen": "You divide a whole number by 25.",
    "notWhen": "You divide by 5 or by 50. Use those moves instead.",
    "steps": [
        {"n": 1, "title": "Times 4", "body": "Multiply the number by 4."},
        {"n": 2, "title": "Move two places", "body": "Divide that product by 100."},
    ],
    "example": {
        "prompt": "75 ÷ 25",
        "pieces": [
            {"text": "75", "step": 1},
            {"text": " ÷ 25", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "75 × 4 = 300"},
            {"step": 2, "text": "300 ÷ 100 = 3"},
        ],
    },
    "shortRange": "25, 50, 75, 100, and 125.",
    "standardRange": "Multiples of 5 up to 250, including every multiple of 25.",
    "ready": True,
    "acceptance": [
        acc({"n": 75}, ["300", "3"], "3"),
        acc({"n": 125}, ["500", "5"], "5"),
        acc({"n": 175}, ["700", "7"], "7"),
        acc({"n": 50}, ["200", "2"], "2"),
        acc({"n": 250}, ["1000", "10"], "10"),
    ],
})
add({
    "id": "g5-decimal-times-10",
    "grade": "5",
    "operation": "multiplication",
    "title": "Decimals times 10",
    "appliesWhen": "You multiply a one-decimal number by 10.",
    "notWhen": "The number is already a whole number.",
    "steps": [
        {"n": 1, "title": "Ones", "body": "Multiply the ones by 10."},
        {"n": 2, "title": "Tenths", "body": "The tenths become ones."},
        {"n": 3, "title": "Add", "body": "Add the two parts."},
    ],
    "example": {
        "prompt": "3.6 × 10",
        "pieces": [
            {"text": "3.6", "step": 1},
            {"text": " × 10", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "3 × 10 = 30"},
            {"step": 2, "text": "6 tenths become 6"},
            {"step": 3, "text": "30 + 6 = 36"},
        ],
    },
    "shortRange": "1.1 through 4.9.",
    "standardRange": "1.1 through 9.9.",
    "ready": True,
    "acceptance": [
        acc({"n": 36}, ["30", "6", "36"], "36"),
        acc({"n": 124}, ["120", "4", "124"], "124"),
        acc({"n": 85}, ["80", "5", "85"], "85"),
        acc({"n": 23}, ["20", "3", "23"], "23"),
        acc({"n": 61}, ["60", "1", "61"], "61"),
    ],
})
add({
    "id": "g5-decimal-times-100",
    "grade": "5",
    "operation": "multiplication",
    "title": "Decimals times 100",
    "appliesWhen": "You multiply a one-decimal number by 100.",
    "notWhen": "You are multiplying by 10 only.",
    "steps": [
        {"n": 1, "title": "Ones", "body": "Multiply the ones by 100."},
        {"n": 2, "title": "Tenths", "body": "The tenths become tens."},
        {"n": 3, "title": "Add", "body": "Add the two parts."},
    ],
    "example": {
        "prompt": "3.6 × 100",
        "pieces": [
            {"text": "3.6", "step": 1},
            {"text": " × 100", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "3 × 100 = 300"},
            {"step": 2, "text": "6 tenths become 60"},
            {"step": 3, "text": "300 + 60 = 360"},
        ],
    },
    "shortRange": "1.1 through 4.9.",
    "standardRange": "1.1 through 9.9.",
    "ready": True,
    "acceptance": [
        acc({"n": 36}, ["300", "60", "360"], "360"),
        acc({"n": 124}, ["1200", "40", "1240"], "1240"),
        acc({"n": 85}, ["800", "50", "850"], "850"),
        acc({"n": 23}, ["200", "30", "230"], "230"),
        acc({"n": 61}, ["600", "10", "610"], "610"),
    ],
})
add({
    "id": "g5-decimal-div-10",
    "grade": "5",
    "operation": "division",
    "title": "Decimals divided by 10",
    "appliesWhen": "You divide a one-decimal number by 10.",
    "notWhen": "The number is a whole number. Move that point one place.",
    "steps": [
        {"n": 1, "title": "Ones", "body": "Divide the ones by 10."},
        {"n": 2, "title": "Tenths", "body": "Divide the tenths by 10. They become hundredths."},
        {"n": 3, "title": "Add", "body": "Add the two parts."},
    ],
    "example": {
        "prompt": "4.6 ÷ 10",
        "pieces": [
            {"text": "4.6", "step": 1},
            {"text": " ÷ 10", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "4 ÷ 10 = 0.4"},
            {"step": 2, "text": "6 hundredths is 0.06"},
            {"step": 3, "text": "0.4 + 0.06 = 0.46"},
        ],
    },
    "shortRange": "1.1 through 4.9.",
    "standardRange": "1.1 through 9.9.",
    "ready": True,
    "acceptance": [
        acc({"n": 46}, ["0.4", "0.06", "0.46"], "0.46"),
        acc({"n": 124}, ["1.2", "0.04", "1.24"], "1.24"),
        acc({"n": 38}, ["0.3", "0.08", "0.38"], "0.38"),
        acc({"n": 75}, ["0.7", "0.05", "0.75"], "0.75"),
        acc({"n": 23}, ["0.2", "0.03", "0.23"], "0.23"),
    ],
})
add({
    "id": "g5-div-1000",
    "grade": "5",
    "operation": "division",
    "title": "Divide by 1000",
    "appliesWhen": "You divide a multiple of 10 by 1000. Shift the digits three places.",
    "notWhen": "You are dividing by 10 or 100 only.",
    "steps": [
        {"n": 1, "title": "Divide by 10", "body": "Divide by 10 first."},
        {"n": 2, "title": "Divide by 10 again", "body": "Divide that by 10."},
        {"n": 3, "title": "Once more", "body": "Divide by 10 a third time. That is divide by 1000."},
    ],
    "example": {
        "prompt": "3600 ÷ 1000",
        "pieces": [
            {"text": "3600", "step": 1},
            {"text": " ÷ 1000", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "3600 ÷ 10 = 360"},
            {"step": 2, "text": "360 ÷ 10 = 36"},
            {"step": 3, "text": "36 ÷ 10 = 3.6"},
        ],
    },
    "shortRange": "Multiples of 10 up to 400.",
    "standardRange": "Multiples of 10 up to 5000.",
    "ready": True,
    "acceptance": [
        acc({"n": 3600}, ["360", "36", "3.6"], "3.6"),
        acc({"n": 2500}, ["250", "25", "2.5"], "2.5"),
        acc({"n": 480}, ["48", "4.8", "0.48"], "0.48"),
        acc({"n": 80}, ["8", "0.8", "0.08"], "0.08"),
        acc({"n": 1500}, ["150", "15", "1.5"], "1.5"),
    ],
})
add({
    "id": "g5-add-tenths",
    "grade": "5",
    "operation": "addition",
    "title": "Add tenths",
    "appliesWhen": "You add two numbers that have one decimal place.",
    "notWhen": "Both numbers are whole.",
    "steps": [
        {"n": 1, "title": "Add the tenths", "body": "Add the tenths digits."},
        {"n": 2, "title": "Ones from tenths", "body": "10 tenths make 1. The rest stay as tenths."},
        {"n": 3, "title": "Add the ones", "body": "Add the ones, including any one you carried."},
    ],
    "example": {
        "prompt": "1.8 + 2.5",
        "pieces": [
            {"text": "1.8", "step": 1},
            {"text": " + 2.5", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "8 + 5 = 13"},
            {"step": 2, "text": "13 tenths make 1 one"},
            {"step": 3, "text": "1.8 + 2.5 = 4.3"},
        ],
    },
    "shortRange": "Numbers under 5.",
    "standardRange": "Numbers under 10.",
    "ready": True,
    "acceptance": [
        acc({"a": 14, "b": 25}, ["9", "0", "3.9"], "3.9"),
        acc({"a": 18, "b": 25}, ["13", "1", "4.3"], "4.3"),
        acc({"a": 26, "b": 17}, ["13", "1", "4.3"], "4.3"),
        acc({"a": 9, "b": 4}, ["13", "1", "1.3"], "1.3"),
        acc({"a": 35, "b": 45}, ["10", "1", "8"], "8"),
    ],
})
add({
    "id": "g5-sub-tenths",
    "grade": "5",
    "operation": "subtraction",
    "title": "Subtract tenths",
    "appliesWhen": "You subtract one-decimal numbers and the tenths digit is too small.",
    "notWhen": "The tenths digit is large enough. Subtract it directly.",
    "steps": [
        {"n": 1, "title": "Borrow", "body": "Take 1 one, so the tenths become 10 more."},
        {"n": 2, "title": "Ones left", "body": "Subtract the ones after the borrow."},
        {"n": 3, "title": "Write it", "body": "Join the ones and the tenths."},
    ],
    "example": {
        "prompt": "3.2 − 1.5",
        "pieces": [
            {"text": "3.2", "step": 1},
            {"text": " − 1.5", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "12 − 5 = 7"},
            {"step": 2, "text": "2 − 1 = 1"},
            {"step": 3, "text": "3.2 − 1.5 = 1.7"},
        ],
    },
    "shortRange": "The larger number is under 5.",
    "standardRange": "One-decimal numbers that need a borrow.",
    "ready": True,
    "acceptance": [
        acc({"a": 32, "b": 15}, ["7", "1", "1.7"], "1.7"),
        acc({"a": 41, "b": 26}, ["5", "1", "1.5"], "1.5"),
        acc({"a": 50, "b": 14}, ["6", "3", "3.6"], "3.6"),
        acc({"a": 23, "b": 8}, ["5", "1", "1.5"], "1.5"),
        acc({"a": 64, "b": 39}, ["5", "2", "2.5"], "2.5"),
    ],
})
add({
    "id": "g5-tenths-times",
    "grade": "5",
    "operation": "multiplication",
    "title": "Tenths times a digit",
    "appliesWhen": "You multiply a one-decimal number by one digit.",
    "notWhen": "Both numbers are whole.",
    "steps": [
        {"n": 1, "title": "Tenths", "body": "Multiply the number of tenths by the digit."},
        {"n": 2, "title": "Ones", "body": "10 tenths make 1. Write the product in ones."},
    ],
    "example": {
        "prompt": "1.5 × 4",
        "pieces": [
            {"text": "1.5", "step": 1},
            {"text": " × 4", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "15 × 4 = 60"},
            {"step": 2, "text": "60 tenths is 6"},
        ],
    },
    "shortRange": "Tenths 0.5 through 2, factor 2 through 4.",
    "standardRange": "One decimal times 2 through 8.",
    "ready": True,
    "acceptance": [
        acc({"n": 15, "f": 4}, ["60", "6"], "6"),
        acc({"n": 25, "f": 6}, ["150", "15"], "15"),
        acc({"n": 6, "f": 7}, ["42", "4.2"], "4.2"),
        acc({"n": 12, "f": 8}, ["96", "9.6"], "9.6"),
        acc({"n": 34, "f": 2}, ["68", "6.8"], "6.8"),
    ],
})
add({
    "id": "g5-half",
    "grade": "5",
    "operation": "multiplication",
    "title": "Half of a number",
    "appliesWhen": "You find half of an even two-digit number.",
    "notWhen": "The number is odd.",
    "steps": [
        {"n": 1, "title": "Half the tens", "body": "Take half of the tens."},
        {"n": 2, "title": "Half the ones", "body": "Take half of the ones."},
        {"n": 3, "title": "Add", "body": "Add the two halves."},
    ],
    "example": {
        "prompt": "1/2 × 36",
        "pieces": [
            {"text": "1/2", "step": 1},
            {"text": " × 36", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "Half of 30 is 15"},
            {"step": 2, "text": "Half of 6 is 3"},
            {"step": 3, "text": "15 + 3 = 18"},
        ],
    },
    "shortRange": "12 through 38.",
    "standardRange": "Even numbers from 12 through 78.",
    "ready": True,
    "acceptance": [
        acc({"n": 36}, ["15", "3", "18"], "18"),
        acc({"n": 48}, ["20", "4", "24"], "24"),
        acc({"n": 14}, ["5", "2", "7"], "7"),
        acc({"n": 52}, ["25", "1", "26"], "26"),
        acc({"n": 76}, ["35", "3", "38"], "38"),
    ],
})
add({
    "id": "g5-fraction-of",
    "grade": "5",
    "operation": "multiplication",
    "title": "Fraction of a quantity",
    "appliesWhen": "You find 2/5, 3/5, 3/4, or 4/5 of a whole number that divides exactly.",
    "notWhen": "The fraction is one half. Split that number instead.",
    "steps": [
        {"n": 1, "title": "One part", "body": "Divide by the denominator."},
        {"n": 2, "title": "Several parts", "body": "Multiply that part by the numerator."},
    ],
    "example": {
        "prompt": "3/4 × 20",
        "pieces": [
            {"text": "3/4", "step": 2},
            {"text": " × 20", "step": 1},
        ],
        "notes": [
            {"step": 1, "text": "1/4 of 20 is 5"},
            {"step": 2, "text": "5 × 3 = 15"},
        ],
    },
    "shortRange": "Wholes up to 20.",
    "standardRange": "Wholes that divide exactly, up to 50.",
    "ready": True,
    "acceptance": [
        acc({"p": 3, "q": 4, "n": 20}, ["5", "15"], "15"),
        acc({"p": 3, "q": 4, "n": 36}, ["9", "27"], "27"),
        acc({"p": 2, "q": 5, "n": 30}, ["6", "12"], "12"),
        acc({"p": 4, "q": 5, "n": 45}, ["9", "36"], "36"),
        acc({"p": 3, "q": 5, "n": 20}, ["4", "12"], "12"),
    ],
})
add({
    "id": "g5-percent-50",
    "grade": "5",
    "operation": "percent",
    "title": "Fifty percent",
    "appliesWhen": "You need 50% of a price. 50% is one half.",
    "notWhen": "The percent is 10% or 25%.",
    "steps": [
        {"n": 1, "title": "The divisor", "body": "50% means one half, so you divide by 2."},
        {"n": 2, "title": "The part", "body": "Divide the price by 2."},
    ],
    "example": {
        "prompt": "50% of $80",
        "pieces": [
            {"text": "50%", "step": 1},
            {"text": " of ", "step": 0},
            {"text": "$80", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Divide by 2"},
            {"step": 2, "text": "80 ÷ 2 = 40"},
        ],
    },
    "shortRange": "Prices of $20, $40, $60, and $80.",
    "standardRange": "Multiples of $20 from $20 to $200.",
    "ready": True,
    "acceptance": [
        acc({"n": 80}, ["2", "40"], "40"),
        acc({"n": 50}, ["2", "25"], "25"),
        acc({"n": 36}, ["2", "18"], "18"),
        acc({"n": 120}, ["2", "60"], "60"),
        acc({"n": 15}, ["2", "7.5"], "7.5"),
    ],
})
add({
    "id": "g5-percent-25",
    "grade": "5",
    "operation": "percent",
    "title": "Twenty-five percent",
    "appliesWhen": "You need 25% of a price. 25% is one quarter.",
    "notWhen": "The percent is 50% or 10%.",
    "steps": [
        {"n": 1, "title": "Half", "body": "Find half of the price."},
        {"n": 2, "title": "Half again", "body": "Half of that half is 25%."},
    ],
    "example": {
        "prompt": "25% of $80",
        "pieces": [
            {"text": "25%", "step": 1},
            {"text": " of ", "step": 0},
            {"text": "$80", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Half of 80 is 40"},
            {"step": 2, "text": "Half of 40 is 20"},
        ],
    },
    "shortRange": "Prices of $20, $40, $60, and $80.",
    "standardRange": "Multiples of $4 from $4 to $200.",
    "ready": True,
    "acceptance": [
        acc({"n": 80}, ["40", "20"], "20"),
        acc({"n": 100}, ["50", "25"], "25"),
        acc({"n": 60}, ["30", "15"], "15"),
        acc({"n": 36}, ["18", "9"], "9"),
        acc({"n": 48}, ["24", "12"], "12"),
    ],
})
add({
    "id": "g5-percent-20",
    "grade": "5",
    "operation": "percent",
    "title": "Twenty percent",
    "appliesWhen": "You need 20% of a price. 20% is one fifth.",
    "notWhen": "The percent is 10% or 25%.",
    "steps": [
        {"n": 1, "title": "Ten percent", "body": "Find 10% first."},
        {"n": 2, "title": "Double it", "body": "Double that amount. That is 20%."},
    ],
    "example": {
        "prompt": "20% of $80",
        "pieces": [
            {"text": "20%", "step": 1},
            {"text": " of ", "step": 0},
            {"text": "$80", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "10% of 80 is 8"},
            {"step": 2, "text": "8 × 2 = 16"},
        ],
    },
    "shortRange": "Prices of $20, $40, $60, and $80.",
    "standardRange": "Multiples of $10 from $10 to $200.",
    "ready": True,
    "acceptance": [
        acc({"n": 80}, ["8", "16"], "16"),
        acc({"n": 50}, ["5", "10"], "10"),
        acc({"n": 45}, ["4.5", "9"], "9"),
        acc({"n": 100}, ["10", "20"], "20"),
        acc({"n": 30}, ["3", "6"], "6"),
    ],
})
add({
    "id": "g5-percent-75",
    "grade": "5",
    "operation": "percent",
    "title": "Seventy-five percent",
    "appliesWhen": "You need 75% of a price. 75% is a half plus a quarter.",
    "notWhen": "The percent is 50% or 25% on its own.",
    "steps": [
        {"n": 1, "title": "Half", "body": "Find 50%."},
        {"n": 2, "title": "Quarter", "body": "Find 25%."},
        {"n": 3, "title": "Add", "body": "Add the half and the quarter."},
    ],
    "example": {
        "prompt": "75% of $80",
        "pieces": [
            {"text": "75%", "step": 3},
            {"text": " of ", "step": 0},
            {"text": "$80", "step": 1},
        ],
        "notes": [
            {"step": 1, "text": "50% is 40"},
            {"step": 2, "text": "25% is 20"},
            {"step": 3, "text": "40 + 20 = 60"},
        ],
    },
    "shortRange": "Prices of $20, $40, $60, and $80.",
    "standardRange": "Multiples of $4 from $4 to $200.",
    "ready": True,
    "acceptance": [
        acc({"n": 80}, ["40", "20", "60"], "60"),
        acc({"n": 40}, ["20", "10", "30"], "30"),
        acc({"n": 100}, ["50", "25", "75"], "75"),
        acc({"n": 16}, ["8", "4", "12"], "12"),
        acc({"n": 48}, ["24", "12", "36"], "36"),
    ],
})
add({
    "id": "g5-round-whole",
    "grade": "5",
    "operation": "addition",
    "title": "Round to a whole",
    "appliesWhen": "You round a one-decimal number to the nearest whole number. 5 or more rounds up.",
    "notWhen": "The number is already a whole number.",
    "steps": [
        {"n": 1, "title": "The tenths", "body": "Look at the tenths digit."},
        {"n": 2, "title": "Round", "body": "5 or more rounds up. 4 or less stays down."},
    ],
    "example": {
        "prompt": "round 3.6 to 1",
        "pieces": [
            {"text": "3.6", "step": 1},
            {"text": " → 4", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Tenths digit is 6"},
            {"step": 2, "text": "6 rounds up to 4"},
        ],
    },
    "shortRange": "1.1 through 4.9.",
    "standardRange": "1.1 through 9.9.",
    "ready": True,
    "acceptance": [
        acc({"n": 36}, ["6", "4"], "4"),
        acc({"n": 34}, ["4", "3"], "3"),
        acc({"n": 25}, ["5", "3"], "3"),
        acc({"n": 78}, ["8", "8"], "8"),
        acc({"n": 12}, ["2", "1"], "1"),
    ],
})
add({
    "id": "g5-round-tenth",
    "grade": "5",
    "operation": "addition",
    "title": "Round to a tenth",
    "appliesWhen": "You round a two-decimal number to the nearest tenth. 5 or more rounds up.",
    "notWhen": "The number already has one decimal place.",
    "steps": [
        {"n": 1, "title": "The hundredths", "body": "Look at the hundredths digit."},
        {"n": 2, "title": "Round", "body": "5 or more rounds up. 4 or less stays down."},
    ],
    "example": {
        "prompt": "round 3.64 to 0.1",
        "pieces": [
            {"text": "3.64", "step": 1},
            {"text": " → 3.6", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Hundredths digit is 4"},
            {"step": 2, "text": "4 stays at 3.6"},
        ],
    },
    "shortRange": "1.01 through 3.99.",
    "standardRange": "1.01 through 9.99.",
    "ready": True,
    "acceptance": [
        acc({"n": 364}, ["4", "3.6"], "3.6"),
        acc({"n": 366}, ["6", "3.7"], "3.7"),
        acc({"n": 255}, ["5", "2.6"], "2.6"),
        acc({"n": 123}, ["3", "1.2"], "1.2"),
        acc({"n": 408}, ["8", "4.1"], "4.1"),
    ],
})
add({
    "id": "g5-square-teen",
    "grade": "5",
    "operation": "multiplication",
    "title": "Teen squares",
    "appliesWhen": "You square a number from 11 to 19, except 15.",
    "notWhen": "The number ends in 5. Put 25 on the end of that product.",
    "steps": [
        {"n": 1, "title": "The cross", "body": "Multiply 20 by the ones digit."},
        {"n": 2, "title": "The ones square", "body": "Square the ones digit."},
        {"n": 3, "title": "Add to 100", "body": "Add 100, the cross, and the ones square."},
    ],
    "example": {
        "prompt": "13²",
        "pieces": [
            {"text": "13²", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "20 × 3 = 60"},
            {"step": 2, "text": "3 × 3 = 9"},
            {"step": 3, "text": "100 + 60 + 9 = 169"},
        ],
    },
    "shortRange": "11 through 14.",
    "standardRange": "11 through 19, except 15.",
    "ready": True,
    "acceptance": [
        acc({"n": 13}, ["60", "9", "169"], "169"),
        acc({"n": 11}, ["20", "1", "121"], "121"),
        acc({"n": 12}, ["40", "4", "144"], "144"),
        acc({"n": 16}, ["120", "36", "256"], "256"),
        acc({"n": 19}, ["180", "81", "361"], "361"),
    ],
})
add({
    "id": "g5-cube",
    "grade": "5",
    "operation": "multiplication",
    "title": "Cubes",
    "appliesWhen": "You cube a number from 2 to 10.",
    "notWhen": "You only need the square.",
    "steps": [
        {"n": 1, "title": "Square", "body": "Multiply the number by itself."},
        {"n": 2, "title": "Times again", "body": "Multiply that square by the number once more."},
    ],
    "example": {
        "prompt": "4³",
        "pieces": [
            {"text": "4³", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "4 × 4 = 16"},
            {"step": 2, "text": "16 × 4 = 64"},
        ],
    },
    "shortRange": "2 through 5.",
    "standardRange": "2 through 10.",
    "ready": True,
    "acceptance": [
        acc({"n": 2}, ["4", "8"], "8"),
        acc({"n": 3}, ["9", "27"], "27"),
        acc({"n": 4}, ["16", "64"], "64"),
        acc({"n": 5}, ["25", "125"], "125"),
        acc({"n": 10}, ["100", "1000"], "1000"),
    ],
})
add({
    "id": "g5-times-50",
    "grade": "5",
    "operation": "multiplication",
    "title": "Times 50",
    "appliesWhen": "You multiply a whole number by 50.",
    "notWhen": "You are multiplying by 5 or by 100.",
    "steps": [
        {"n": 1, "title": "Times 100", "body": "Multiply by 100."},
        {"n": 2, "title": "Half", "body": "Take half of that. That is times 50."},
    ],
    "example": {
        "prompt": "16 × 50",
        "pieces": [
            {"text": "16", "step": 1},
            {"text": " × 50", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "16 × 100 = 1600"},
            {"step": 2, "text": "Half of 1600 is 800"},
        ],
    },
    "shortRange": "2 through 12.",
    "standardRange": "2 through 40.",
    "ready": True,
    "acceptance": [
        acc({"n": 16}, ["1600", "800"], "800"),
        acc({"n": 24}, ["2400", "1200"], "1200"),
        acc({"n": 7}, ["700", "350"], "350"),
        acc({"n": 18}, ["1800", "900"], "900"),
        acc({"n": 35}, ["3500", "1750"], "1750"),
    ],
})
add({
    "id": "g5-times-25",
    "grade": "5",
    "operation": "multiplication",
    "title": "Times 25",
    "appliesWhen": "You multiply a whole number by 25.",
    "notWhen": "You are multiplying by 5 or dividing by 25.",
    "steps": [
        {"n": 1, "title": "Times 100", "body": "Multiply by 100."},
        {"n": 2, "title": "Half", "body": "Take half. That is times 50."},
        {"n": 3, "title": "Half again", "body": "Take half again. That is times 25."},
    ],
    "example": {
        "prompt": "16 × 25",
        "pieces": [
            {"text": "16", "step": 1},
            {"text": " × 25", "step": 3},
        ],
        "notes": [
            {"step": 1, "text": "16 × 100 = 1600"},
            {"step": 2, "text": "Half is 800"},
            {"step": 3, "text": "Half again is 400"},
        ],
    },
    "shortRange": "2 through 12.",
    "standardRange": "2 through 40.",
    "ready": True,
    "acceptance": [
        acc({"n": 16}, ["1600", "800", "400"], "400"),
        acc({"n": 12}, ["1200", "600", "300"], "300"),
        acc({"n": 8}, ["800", "400", "200"], "200"),
        acc({"n": 36}, ["3600", "1800", "900"], "900"),
        acc({"n": 7}, ["700", "350", "175"], "175"),
    ],
})
add({
    "id": "g5-percent-10",
    "grade": "5",
    "operation": "percent",
    "title": "Ten percent",
    "appliesWhen": "You need 10% of a whole-dollar price.",
    "notWhen": "The percent is 15% or 20%. Those are not one tenth.",
    "steps": [
        {"n": 1, "title": "The divisor", "body": "10% means one tenth, so you divide by 10."},
        {"n": 2, "title": "The part", "body": "Divide the price by 10. That amount is 10%."},
    ],
    "example": {
        "prompt": "10% of $80",
        "pieces": [
            {"text": "10%", "step": 1},
            {"text": " of ", "step": 0},
            {"text": "$80", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Divide by 10"},
            {"step": 2, "text": "80 ÷ 10 = 8"},
        ],
    },
    "shortRange": "Prices of $100 and $200.",
    "standardRange": "Multiples of $10 from $10 to $200.",
    "ready": True,
    "acceptance": [
        acc({"n": 80}, ["10", "8"], "8"),
        acc({"n": 50}, ["10", "5"], "5"),
        acc({"n": 10}, ["10", "1"], "1"),
        acc({"n": 200}, ["10", "20"], "20"),
        acc({"n": 120}, ["10", "12"], "12"),
    ],
})
add({
    "id": "g5-percent-5",
    "grade": "5",
    "operation": "percent",
    "title": "Five percent",
    "appliesWhen": "You need 5% of a whole-dollar price.",
    "notWhen": "The question asks for 10% only, or for a percent other than 5.",
    "steps": [
        {"n": 1, "title": "Ten percent first", "body": "Find 10% of the price."},
        {"n": 2, "title": "Take half", "body": "5% is half of that 10%."},
    ],
    "example": {
        "prompt": "5% of $80",
        "pieces": [
            {"text": "5%", "step": 2},
            {"text": " of ", "step": 0},
            {"text": "$80", "step": 1},
        ],
        "notes": [
            {"step": 1, "text": "10% of 80 is 8"},
            {"step": 2, "text": "Half of 8 is 4"},
        ],
    },
    "shortRange": "Multiples of $20.",
    "standardRange": "Multiples of $10 from $10 to $200.",
    "ready": True,
    "acceptance": [
        acc({"n": 80}, ["8", "4"], "4"),
        acc({"n": 40}, ["4", "2"], "2"),
        acc({"n": 20}, ["2", "1"], "1"),
        acc({"n": 100}, ["10", "5"], "5"),
        acc({"n": 60}, ["6", "3"], "3"),
    ],
})
add({
    "id": "g5-percent-1",
    "grade": "5",
    "operation": "percent",
    "title": "One percent",
    "appliesWhen": "You need 1% of a whole-dollar price.",
    "notWhen": "The question asks for 10%. One percent is a hundredth, not a tenth.",
    "steps": [
        {"n": 1, "title": "The divisor", "body": "1% means one hundredth, so you divide by 100."},
        {"n": 2, "title": "The part", "body": "Divide the price by 100."},
    ],
    "example": {
        "prompt": "1% of $80",
        "pieces": [
            {"text": "1%", "step": 1},
            {"text": " of ", "step": 0},
            {"text": "$80", "step": 2},
        ],
        "notes": [
            {"step": 1, "text": "Divide by 100"},
            {"step": 2, "text": "80 ÷ 100 = 0.8"},
        ],
    },
    "shortRange": "Multiples of $100.",
    "standardRange": "Multiples of $10 from $10 to $200.",
    "ready": True,
    "acceptance": [
        acc({"n": 80}, ["100", "0.8"], "0.8"),
        acc({"n": 50}, ["100", "0.5"], "0.5"),
        acc({"n": 100}, ["100", "1"], "1"),
        acc({"n": 25}, ["100", "0.25"], "0.25"),
        acc({"n": 10}, ["100", "0.1"], "0.1"),
    ],
})

path = Path(__file__).resolve().parents[1] / "assets" / "tricks" / "catalog.json"
path.parent.mkdir(parents=True, exist_ok=True)
path.write_text(json.dumps({"tricks": tricks}, indent=2) + "\n")
print(f"wrote {len(tricks)} tricks to {path}")
