import unittest
import subs

TEXT = "오늘은 아이랑 처음으로 캠핑을 와 봤는데 생각보다 너무 좋아서 다음 달에 또 올 거예요"
WORDS = [{"text": t, "start": i * .4, "end": i * .4 + .35} for i, t in enumerate(TEXT.split())]
GOOD = ["오늘은 아이랑 처음으로", "캠핑을 와 봤는데", "생각보다 너무 좋아서", "다음 달에", "또 올 거예요"]


class T(unittest.TestCase):
    def test_good(self):
        self.assertEqual(subs.check(WORDS, GOOD, 16), ([], [], []))

    def test_dropped_word_and_respacing_are_errors(self):
        self.assertTrue(subs.check(WORDS, GOOD[:-1] + ["또 거예요"], 16)[0])
        self.assertTrue(subs.check(WORDS, GOOD[:1] + ["캠핑을 와봤는데"] + GOOD[2:], 16)[0])

    def test_typo_fix_is_note(self):
        e, l, n = subs.check(WORDS, ["오늘은 아이랑 처음으루"] + GOOD[1:], 16)
        self.assertEqual((e, l, len(n)), ([], [], 1))

    def test_only_long_line_is_sent_back(self):
        replies = iter([[GOOD[0] + " " + GOOD[1]] + GOOD[2:], GOOD[:2]])
        asked = []
        out = subs.auto(WORDS, 16, lambda p: (asked.append(p), next(replies))[1])
        self.assertEqual(out, GOOD)
        self.assertEqual(len(asked), 2)
        self.assertIn("대상: " + GOOD[0] + " " + GOOD[1], asked[1])

    def test_cues(self):
        c = subs.cues(WORDS, GOOD)
        self.assertEqual(c[1][0], WORDS[3]["start"])
        self.assertTrue(all(a[1] <= b[0] for a, b in zip(c, c[1:])))

    def test_stamp_carries(self):
        self.assertEqual(subs.stamp(59.9999, ",", 3), "00:01:00,000")


unittest.main()
