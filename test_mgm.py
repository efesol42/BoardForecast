import requests
import json

headers = {
    'Origin': 'https://www.mgm.gov.tr',
    'Referer': 'https://www.mgm.gov.tr/',
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
}

# 1. Get merkez info for Bursa / Uludag Kayak Merkezi
url_merkez = "https://servis.mgm.gov.tr/web/merkezler?il=Bursa&ilce=Uluda%C4%9F%20Kayak%20Merkezi"
r_merkez = requests.get(url_merkez, headers=headers)
print("Merkez:", r_merkez.status_code)
merkez_data = r_merkez.json()
print(json.dumps(merkez_data, indent=2, ensure_ascii=False))

if merkez_data:
    merkez_id = merkez_data[0].get('merkezId')
    
    # 2. Get sondurum (current weather)
    url_sondurum = f"https://servis.mgm.gov.tr/web/sondurumlar?merkezid={merkez_id}"
    r_son = requests.get(url_sondurum, headers=headers)
    print("\nSondurum:", r_son.status_code)
    print(json.dumps(r_son.json(), indent=2, ensure_ascii=False))
    
    # 3. Get gunluk tahmin (daily forecast)
    url_gunluk = f"https://servis.mgm.gov.tr/web/tahminler/gunluk?istno={merkez_id}"
    r_gunluk = requests.get(url_gunluk, headers=headers)
    print("\nGunluk:", r_gunluk.status_code)
    print(json.dumps(r_gunluk.json(), indent=2, ensure_ascii=False))
