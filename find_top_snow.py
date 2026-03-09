import requests
import json

headers = {'Origin':'https://www.mgm.gov.tr', 'Referer':'https://www.mgm.gov.tr/', 'User-Agent':'Mozilla/5.0'}
r = requests.get('https://servis.mgm.gov.tr/web/sondurumlar', headers=headers)

if r.status_code == 200:
    data = r.json()
    # Sort by snow depth
    snow_stations = []
    for d in data:
        k = d.get('karYukseklik', -9999)
        if k != -9999 and k > 0:
            snow_stations.append(d)
    
    snow_stations.sort(key=lambda x: x.get('karYukseklik', 0), reverse=True)
    print("TOP SNOW DEPTH STATONS:")
    for s in snow_stations[:20]:
        print(f"istNo: {s.get('istNo')}, kar: {s.get('karYukseklik')}")
