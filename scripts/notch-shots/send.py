# Opens a dynamicnotch:// URL: send.py <activity|alert|end> key=value ...
import sys, subprocess, urllib.parse, json
# send.py <action> key=value ...   (items=<json> allowed)
action = sys.argv[1]
fields = dict(a.split("=", 1) for a in sys.argv[2:])
url = f"dynamicnotch://{action}?" + urllib.parse.urlencode(fields, quote_via=urllib.parse.quote)
subprocess.run(["open", "-g", url], check=True)
