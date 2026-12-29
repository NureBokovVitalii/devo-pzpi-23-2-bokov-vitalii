# -*- coding: utf-8 -*-
"""Створює seed-ISO cloud-init (NoCloud, мітка тому cidata) для ВМ Debian 12.

    python make_seed.py main   -> seed-main.iso  (керуючий вузол / основна ВМ, користувач vitalii)
    python make_seed.py web1   -> seed-web1.iso  (цільовий сервер ЛР4, користувач deployer)
"""
import io
import sys
from pathlib import Path

import pycdlib

HERE = Path(__file__).resolve().parent
PUB = (HERE / "keys" / "id_ed25519.pub").read_text(encoding="utf-8").strip()

PROFILES = {
    # name: (hostname, user, mac внутрішньої мережі, адреса у внутрішній мережі)
    "main": ("devops-lab", "vitalii", "52:54:00:56:00:10", "192.168.56.10/24"),
    "web1": ("web1", "deployer", "52:54:00:56:01:01", "192.168.56.101/24"),
}


def build(profile: str):
    host, user, mac2, ip2 = PROFILES[profile]
    user_data = f"""#cloud-config
hostname: {host}
manage_etc_hosts: true
timezone: Europe/Kyiv
ssh_pwauth: false
users:
  - name: {user}
    gecos: DevOps lab user
    groups: [sudo, adm, systemd-journal]
    shell: /bin/bash
    sudo: "ALL=(ALL) NOPASSWD:ALL"
    lock_passwd: true
    ssh_authorized_keys:
      - {PUB}
"""
    meta_data = f"instance-id: iid-{host}-001\nlocal-hostname: {host}\n"
    # перший адаптер — NAT (user-mode, DHCP), другий — внутрішня мережа між ВМ (статична адреса)
    network = f"""version: 2
ethernets:
  nat0:
    match:
      macaddress: "{'52:54:00:12:34:10' if profile == 'main' else '52:54:00:12:34:11'}"
    set-name: ens-nat
    dhcp4: true
  lan0:
    match:
      macaddress: "{mac2}"
    set-name: ens-lan
    dhcp4: false
    addresses: [{ip2}]
"""
    iso = pycdlib.PyCdlib()
    iso.new(interchange_level=3, joliet=3, rock_ridge="1.09", vol_ident="cidata")
    for name, text in (("user-data", user_data), ("meta-data", meta_data), ("network-config", network)):
        data = text.encode("utf-8")
        iso_name = "/" + name.replace("-", "_").upper() + ".;1"
        iso.add_fp(io.BytesIO(data), len(data), iso_name, rr_name=name, joliet_path="/" + name)
    out = HERE / f"seed-{profile}.iso"
    iso.write(str(out))
    iso.close()
    (HERE / f"user-data-{profile}.yaml").write_text(user_data, encoding="utf-8")
    print("written", out)


if __name__ == "__main__":
    for p in sys.argv[1:] or ["main"]:
        build(p)
