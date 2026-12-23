import importlib.util
import pathlib
import tempfile
import shutil
import unittest
import struct
import re

ROOT=pathlib.Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("whittaker", ROOT/"tools/analyze-whittaker.py")
tool=importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)

class WhittakerTests(unittest.TestCase):
    def test_asset_layout(self):
        chunks=[(ROOT/"assets"/name).read_bytes() for name,_ in tool.ASSETS]
        self.assertEqual(len(b"".join(chunks)),0x77000)
        for data,(_,size) in zip(chunks,tool.ASSETS):
            self.assertEqual(len(data),size)
        music=b"".join(chunks[3:])
        self.assertEqual(len(music),0x43000)
        self.assertEqual(music[0x152e:0x1532],bytes.fromhex("0003a600"))
        self.assertEqual(music[0x2ef98],0xff)
        self.assertEqual(music[0x3e734:0x3e738],b"\0"*4)
    def test_pack_independent_of_original(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=pathlib.Path(tmp)
            shutil.copytree(ROOT/"assets",root/"assets")
            data=tool.prepare(root)
            self.assertEqual(data[:8],b"WHIT\0\0\0\x01")
            self.assertEqual((root/"build/whittaker.dat").read_bytes(),data)
            self.assertFalse((root/"original").exists())
            p=root/"assets/display/splash-pages.bin"
            p.write_bytes(b"bad")
            with self.assertRaises(ValueError):
                tool.prepare(root)
    def test_theme_table(self):
        s=(ROOT/"src/replay.s").read_text().split("ThemeTable:",1)[1]
        rows=re.findall(r"dc\.l\s+\$([0-9a-f]+),\$([0-9a-f]+),(\d+)",s)
        self.assertEqual(len(rows),25)
        self.assertEqual(len(set(rows)),25)
        for a,b,n in rows:
            self.assertTrue(0<=int(a,16)<0x43000)
            self.assertTrue(0<=int(b,16)<0x43000)
    def test_scrolltext(self):
        text=(ROOT/"assets/scrolltext.txt").read_bytes()
        self.assertTrue(text)
        self.assertTrue(all(32<=v<=95 for v in text))
        self.assertIn(b"FENZIE",text)
    def test_original_unchanged(self):
        original=ROOT/"original/DEFJAM-WhittakerMus.dms"
        if original.exists():
            self.assertEqual(tool.sha(original.read_bytes()),tool.DMS_SHA)

if __name__=="__main__":
    unittest.main()
