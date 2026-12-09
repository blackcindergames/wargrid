"""Diagnostic: flatten an xctrace export table (resolving id/ref) to TSV. usage: xtable.py <export.xml>"""
import sys
import xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
schema = root.find(".//schema")
cols = [c.find("mnemonic").text for c in schema.findall("col")]
ids = {}
def val(e):
    if "ref" in e.attrib: return ids.get(e.attrib["ref"], "")
    v = e.attrib.get("fmt", e.text or "")
    if e.tag in ("start-time", "duration", "event-time") and e.text: v = e.text
    if "id" in e.attrib: ids[e.attrib["id"]] = v
    for c in e: val(c)
    return v
print("\t".join(cols))
for row in root.iter("row"):
    print("\t".join(val(c) for c in row))
