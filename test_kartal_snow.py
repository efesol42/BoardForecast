import requests
import json

headers = {'Origin':'https://www.mgm.gov.tr', 'Referer':'https://www.mgm.gov.tr/', 'User-Agent':'Mozilla/5.0'}

print("--- KARTALKAYA CURRENT ---")
r = requests.get('https://servis.mgm.gov.tr/web/sondurumlar?merkezid=91410', headers=headers)
print(r.text)

print("\n--- ULUDAĞ CURRENT ---")
r2 = requests.get('https://servis.mgm.gov.tr/web/sondurumlar?merkezid=91618', headers=headers)
print(r2.text)
