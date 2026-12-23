#!/usr/bin/env python3
"""Build a verified Whittaker Music-Mix resource pack; unpack original DMS on demand."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
import os
import struct
import zlib

ROOT = Path(__file__).resolve().parents[1]
DMS_SHA = "adf49e9ee49ee22d9377c1d8fb6bbfadd30d2705fb4c14185a4de1c01f9352b6"
ADF_SHA = "6fa86ba39a138fe930ccc495fcb27d2ae5e0ba73ab72895506f7024428378b99"
ASSETS = (
    ("display/splash-pages.bin", 0x14000),
    ("audio/splash-replay.bin", 0x10000),
    ("display/menu-graphics.bin", 0x10000),
    ("audio/synth-bank.bin", 0xcfe),
    ("audio/whittaker-two-themes.bin", 0xa100),
    ("audio/whittaker-bank-a.bin", 0xa700),
    ("audio/whittaker-bank-b.bin", 0xf000),
    ("audio/whittaker-bmx-bank.bin", 0xa694),
    ("audio/whittaker-bank-c.bin", 0xf02a),
    ("audio/whittaker-ten-themes.bin", 0x5444),
)
def sha(data):
    return hashlib.sha256(data).hexdigest()

def prepare(root=ROOT):
    parts = []
    for name,size in ASSETS:
        data = (root/"assets"/name).read_bytes()
        if len(data) != size:
            raise ValueError(f"{name}: expected {size} bytes, got {len(data)}")
        parts.append(data)
    payload = b"WHIT"+struct.pack(">I",1)+b"".join(parts)
    if len(payload) != 8+0x24000+0x10000+0x43000:
        raise ValueError("invalid resource pack size")
    build = root/"build"
    build.mkdir(exist_ok=True)
    (build/"whittaker.dat").write_bytes(payload)
    return payload

def original(root,xdms,save_build=False):
    meta=json.loads((root/"demo.json").read_text())
    path=(root/meta["original"]["path"]).resolve()
    if path.parent!=(root/"original").resolve() or sha(path.read_bytes())!=DMS_SHA:
        raise ValueError("unexpected source, original left untouched")
    with tempfile.TemporaryDirectory() as tmp:
        target=Path(tmp)/"original.adf"
        subprocess.run([xdms,"t",str(path)],check=True)
        subprocess.run([xdms,"u",str(path),"+"+str(target)],check=True)
        data=target.read_bytes()
    if len(data)!=901120 or sha(data)!=ADF_SHA:
        raise ValueError("unexpected decoded disk")
    d=root/"analysis/generated"
    d.mkdir(parents=True,exist_ok=True)
    (d/"original.adf").write_bytes(data)
    total=0
    for (word,) in struct.iter_unpack(">I",data[:1024]):
        total+=word
        total=(total&0xffffffff)+(total>>32)
    info={"dms_sha256":DMS_SHA,"adf_sha256":ADF_SHA,"adf_crc32":f"{zlib.crc32(data):08x}","format":"DOS0, raw sector loader","boot_checksum_valid":total==0xffffffff,
          "loads":[dict(zip(("length","address","disk_offset"),struct.unpack_from(">III",data,offset))) for offset in range(0x172,0x1ba,12)]}
    (d/"disk.json").write_text(json.dumps(info,indent=2)+"\n")
    if save_build:
        (root/"build").mkdir(exist_ok=True)
        (root/"build/Defjam-WhittakerMusicMix-original.adf").write_bytes(data)
    return data

def adf(executable,ctl,xdftool):
    exe=executable.resolve(strict=True)
    pack=exe.with_name("whittaker.dat")
    data=pack.read_bytes()
    if data[:8]!=b"WHIT\0\0\0\x01" or len(data)!=8+0x24000+0x10000+0x43000:
        raise ValueError("invalid runtime resource pack")
    dest=exe.with_name(exe.name+".adf")
    with tempfile.TemporaryDirectory(dir=exe.parent) as tmp:
        target=Path(tmp)/"refined.adf"
        subprocess.run([ctl,"exe2adf",str(exe),"--boot","--out",str(target)],check=True)
        subprocess.run([xdftool,str(target),"write",str(pack),"whittaker.dat"],check=True)
        check=Path(tmp)/"whittaker.dat"
        subprocess.run([xdftool,str(target),"read","whittaker.dat",str(check)],check=True)
        if check.read_bytes()!=data: raise ValueError("ADF resource verification failed")
        os.replace(target,dest)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--prepare-refined",action="store_true")
    parser.add_argument("--original-adf",action="store_true")
    parser.add_argument("--make-refined-adf",type=Path)
    local_xdms=ROOT.parent.parent/"converters/xdms"
    parser.add_argument("--xdms",default=os.environ.get("XDMS",str(local_xdms) if local_xdms.is_file() else "xdms"))
    parser.add_argument("--copperline-ctl",default=os.environ.get("COPPERLINE_CTL","copperline-ctl"))
    parser.add_argument("--xdftool",default=os.environ.get("XDFTOOL","xdftool"))
    args=parser.parse_args()
    if args.prepare_refined: prepare()
    elif args.make_refined_adf: adf(args.make_refined_adf,args.copperline_ctl,args.xdftool)
    else: original(ROOT,args.xdms,args.original_adf)

if __name__=="__main__":
    main()
