import os
import sys
import unittest


PYTHON_CLIENT_ROOT = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "layout", "usr", "share", "zxtouch", "python")
)
sys.path.insert(0, PYTHON_CLIENT_ROOT)

from zxtouch import colorsearchtasktypes, datahandler, tasktypes  # noqa: E402
from zxtouch.client import zxtouch  # noqa: E402


class ChunkedSocket:
    def __init__(self, chunks):
        self.chunks = [bytes(chunk) for chunk in chunks]
        self.sent = []

    def sendall(self, data):
        self.sent.append(bytes(data))

    def send(self, data):
        self.sent.append(bytes(data))
        return len(data)

    def recv(self, size):
        if not self.chunks:
            return b""
        chunk = self.chunks[0]
        result = chunk[:size]
        if len(result) == len(chunk):
            self.chunks.pop(0)
        else:
            self.chunks[0] = chunk[size:]
        return result


def make_device(chunks):
    device = zxtouch.__new__(zxtouch)
    device.s = ChunkedSocket(chunks)
    device._recv_buffer = bytearray()
    return device


class PickColorsProtocolTests(unittest.TestCase):
    def test_pick_colors(self):
        device = make_device([b"0;;255;;0;;0;;-1;;-1;;-1;;10;;20;;30\r\n"])
        ok, colors = device.pick_colors([(1, 2), (9999, 9999), (3, 4)])
        self.assertTrue(ok)
        self.assertEqual(colors, [(255, 0, 0), (-1, -1, -1), (10, 20, 30)])
        self.assertEqual(
            device.s.sent,
            [datahandler.format_socket_data(tasktypes.TASK_COLOR_PICKER_MULTI, 3, 1, 2, 9999, 9999, 3, 4)],
        )

    def test_pick_colors_rejects_too_many_points(self):
        device = make_device([])
        with self.assertRaises(ValueError):
            device.pick_colors([(0, 0)] * 1001)
        self.assertEqual(device.s.sent, [])

    def test_pick_colors_error_response(self):
        device = make_device([b"-1;;Unable to pick colors.\r\n"])
        ok, message = device.pick_colors([(1, 2)])
        self.assertFalse(ok)
        self.assertIn("Unable to pick colors", message)


class SearchColorMultiProtocolTests(unittest.TestCase):
    def test_search_color_multi_with_limit(self):
        device = make_device([b"0;;42;;10;;20;;30;;40\r\n"])
        ok, result = device.search_color_multi((0, 0, 100, 100), 0, 10, 170, 190, 0, 10, 0, 2)
        self.assertTrue(ok)
        self.assertEqual(result, {"count": 42, "points": [(10, 20), (30, 40)]})
        self.assertEqual(
            device.s.sent,
            [datahandler.format_socket_data(
                tasktypes.TASK_COLOR_SEARCHER,
                colorsearchtasktypes.SEARCH_RGB_MULTI_POINT,
                0, 0, 100, 100, 0, 10, 170, 190, 0, 10, 0, 2,
            )],
        )

    def test_search_color_multi_count_only(self):
        device = make_device([b"0;;7\r\n"])
        ok, result = device.search_color_multi((0, 0, 100, 100), 0, 255, 0, 255, 0, 255)
        self.assertTrue(ok)
        self.assertEqual(result, {"count": 7, "points": []})


if __name__ == "__main__":
    unittest.main()
