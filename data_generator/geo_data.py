"""Real Odisha geography names used by the OISS practice generator.

Sources (fetched 28 Nov 2026):
- Districts: Government of Odisha portal, https://odisha.gov.in/about-us/districts
  ("03 Divisions, 30 Districts, 58 Sub-Divisions, 317 Tahasils and 314 Blocks").
- Sub-divisions and blocks: Odisha Reference Annual 2017 (I&PR Dept), "List of districts,
  sub-divisions, tahsils and blocks of Odisha",
  https://magazines.odisha.gov.in/orissaannualreference/ORA-2017/pdf/page-288-294.pdf
  Extracted by tool from a PDF whose column layout is unclear: 314 blocks found (matches the
  abstract) but only 57 of 58 sub-divisions, and block-to-sub-division mapping is low confidence
  for Gajapati, Keonjhar, Mayurbhanj, Sambalpur and Sundargarh. Verify against LGD before real use.
- ULBs: State Election Commission district-wise list of Municipalities/NACs (2022),
  https://jharsuguda.odisha.gov.in/sites/default/files/2023-06/2022013196.pdf (107 entries)
  + 5 Municipal Corporations + Odagaon NAC (named as excluded from the 2022 elections,
  https://en.wikipedia.org/wiki/2022_Odisha_municipal_elections).
  H&UD Activity Report 2025-26 states 115 ULBs, so 2 ULBs are not identified here.
- Changes from 31 Dec 2025: Puri Municipality upgraded to Municipal Corporation; new NACs
  Loisingha (Balangir), Chandikhol (Jajpur), Jashipur (Mayurbhanj), Basta (Balasore)
  (OrissaPost, Sambad English, Drishti IAS, 31 Dec 2025 - 1 Jan 2026).
"""

# State portal names, in portal order. Value = alias shown in brackets on the portal (if any).
DISTRICTS = [
    ("Angul", ""), ("Boudh", ""), ("Balangir", ""), ("Bargarh", ""), ("Balasore", "Baleswar"),
    ("Bhadrak", ""), ("Cuttack", ""), ("Deogarh", "Debagarh"), ("Dhenkanal", ""), ("Ganjam", ""),
    ("Gajapati", ""), ("Jharsuguda", ""), ("Jajpur", ""), ("Jagatsinghapur", ""), ("Khordha", ""),
    ("Keonjhar", "Kendujhar"), ("Kalahandi", ""), ("Kandhamal", ""), ("Koraput", ""), ("Kendrapara", ""),
    ("Malkangiri", ""), ("Mayurbhanj", ""), ("Nabarangpur", ""), ("Nuapada", ""), ("Nayagarh", ""),
    ("Puri", ""), ("Rayagada", ""), ("Sambalpur", ""), ("Subarnapur", "Sonepur"), ("Sundargarh", ""),
]

# District spellings seen in the sources above (alias -> state portal name).
DISTRICT_ALIASES = [
    ("Baleswar", "Balasore", "State portal (bracketed alias)"),
    ("Debagarh", "Deogarh", "State portal (bracketed alias)"),
    ("Kendujhar", "Keonjhar", "State portal (bracketed alias)"),
    ("Sonepur", "Subarnapur", "State portal (bracketed alias)"),
    ("Khurda", "Khordha", "Odisha Reference Annual 2017; SEC ULB list 2022"),
    ("Sundergarh", "Sundargarh", "Odisha Reference Annual 2017"),
    ("Nawarangpur", "Nabarangpur", "Odisha Reference Annual 2017"),
    ("Kondhamal", "Kandhamal", "Odisha Reference Annual 2017"),
    ("Jagatsinghpur", "Jagatsinghapur", "Odisha Reference Annual 2017; SEC ULB list 2022"),
    ("Baragarh", "Bargarh", "SEC ULB list 2022"),
    ("Nowrangpur", "Nabarangpur", "SEC ULB list 2022"),
    ("Nuapara", "Nuapada", "SEC ULB list 2022"),
    ("Baleshwar", "Balasore", "News reports, Nov 2026 (CM programme at Baleshwar)"),
    ("Bolangir", "Balangir", "Tata Power press release (WESCO circles)"),
    ("Phulbani", "Kandhamal", "District HQ name used as district (ULB list)"),
]

# district (as in ORA-2017) | sub-division (as extracted) | block (as in source)
BLOCKS_ORA = """Angul|Angul|Angul
Angul|Angul|Banarpal
Angul|Angul|Chhendipada
Angul|Athmallik|Athmallik
Angul|Athmallik|Kishorenagar
Angul|Pallahara|Pallahara
Angul|Talcher|Talcher
Angul|Talcher|Kaniha
Balangir|Balangir|Balangir
Balangir|Balangir|Loisingha
Balangir|Balangir|Puintala
Balangir|Balangir|Agalpur
Balangir|Balangir|Deogaon
Balangir|Balangir|Gudvella
Balangir|Patnagarh|Patnagarh
Balangir|Patnagarh|Belpara
Balangir|Patnagarh|Khaprakhol
Balangir|Titilagarh|Titlagarh
Balangir|Titilagarh|Moribahal
Balangir|Titilagarh|Saintala
Balangir|Titilagarh|Bangomunda
Balangir|Titilagarh|Tureikela
Balasore|Balasore|Balasore
Balasore|Balasore|Remuna
Balasore|Balasore|Basta
Balasore|Balasore|Baliapal
Balasore|Balasore|Bhogarai (F)
Balasore|Balasore|Jaleswar
Balasore|Balasore|Bahanaga
Balasore|Balasore|Soro
Balasore|Balasore|Simulia
Balasore|Balasore|Khaira (F)
Balasore|Nilagiri|Nilagiri
Balasore|Nilagiri|Oupada
Bargarh|Bargarh|Bargarh
Bargarh|Bargarh|Barapali
Bargarh|Bargarh|Attabira
Bargarh|Bargarh|Bhatli
Bargarh|Bargarh|Bheden
Bargarh|Bargarh|Ambabhona
Bargarh|Padmapur|Rajborasambar
Bargarh|Padmapur|Paikmal
Bargarh|Padmapur|Jharbandh
Bargarh|Padmapur|Gaisilet-F
Bargarh|Padmapur|Sohela
Bargarh|Padmapur|Bijepur-F
Bhadrak|Bhadrak|Basudevpur
Bhadrak|Bhadrak|Bhadrak
Bhadrak|Bhadrak|Bhandaripokhari
Bhadrak|Bhadrak|Bonth
Bhadrak|Bhadrak|Chandabali
Bhadrak|Bhadrak|Dhamnagar
Bhadrak|Bhadrak|Tihidi
Boudh|Boudh|Boudh
Boudh|Boudh|Harabhanga
Boudh|Boudh|Kantamal
Cuttack|Cuttack|Cuttack Sadar
Cuttack|Cuttack|Kantapara
Cuttack|Cuttack|Mahanga
Cuttack|Cuttack|Niali
Cuttack|Cuttack|Tangi-Choudwar
Cuttack|Cuttack|Salipur
Cuttack|Cuttack|Nischintkoili
Cuttack|Cuttack|Baranga
Cuttack|Athagarh|Athagarh
Cuttack|Athagarh|Tigiria
Cuttack|Athagarh|Baramba
Cuttack|Athagarh|Narasinghpur
Cuttack|Banki|Banki
Cuttack|Banki|Banki-Dampara
Deogarh|Deogarh|Barkote
Deogarh|Deogarh|Riamal
Deogarh|Deogarh|Tileibani
Dhenkanal|Dhenkanal|Dhenkanal Sadar
Dhenkanal|Dhenkanal|Odapada
Dhenkanal|Dhenkanal|Gandia
Dhenkanal|Hindol|Hindol
Dhenkanal|Kamakshyanagar|Bhuban
Dhenkanal|Kamakshyanagar|Kamakshanagar
Dhenkanal|Kamakshyanagar|Parjang
Dhenkanal|Kamakshyanagar|Kankadahada
Gajapati|Paralakhemundi|Paralakhemundi
Gajapati|Paralakhemundi|Kasinagar
Gajapati|Paralakhemundi|Rayagada
Gajapati|Paralakhemundi|Guma
Gajapati|Paralakhemundi|Nuagad
Gajapati|R. Udayagiri|R. Udayagiri
Gajapati|R. Udayagiri|Mohana
Ganjam|Berhampur|Rangeilunda
Ganjam|Berhampur|Kukudakhandi
Ganjam|Berhampur|Digapahandi
Ganjam|Berhampur|Sanakhemundi
Ganjam|Berhampur|Chikiti
Ganjam|Berhampur|Patrapur
Ganjam|Chhatrapur|Chhatrapur
Ganjam|Chhatrapur|Ganjam
Ganjam|Chhatrapur|Khalikote
Ganjam|Chhatrapur|Kodala
Ganjam|Chhatrapur|Hinjilicut
Ganjam|Chhatrapur|Purushottampur
Ganjam|Chhatrapur|Polasara
Ganjam|Chhatrapur|K.S. Nagar
Ganjam|Bhanjanagar|Bhanjanagar
Ganjam|Bhanjanagar|Belaguntha
Ganjam|Bhanjanagar|Buguda
Ganjam|Bhanjanagar|Jagannathprasad
Ganjam|Bhanjanagar|Aska
Ganjam|Bhanjanagar|Dharakot
Ganjam|Bhanjanagar|Seragarh
Ganjam|Bhanjanagar|Sorada
Jagatsinghpur|Jagatsinghpur|Balikuda
Jagatsinghpur|Jagatsinghpur|Biridi
Jagatsinghpur|Jagatsinghpur|Erasama
Jagatsinghpur|Jagatsinghpur|Jagatsinghpur
Jagatsinghpur|Jagatsinghpur|Naugaon
Jagatsinghpur|Jagatsinghpur|Raghunathpur
Jagatsinghpur|Jagatsinghpur|Tirtol
Jagatsinghpur|Jagatsinghpur|Kujanga
Jajpur|Jajpur|Dasarathapur
Jajpur|Jajpur|Dangadi
Jajpur|Jajpur|Dharmasala
Jajpur|Jajpur|Jajpur
Jajpur|Jajpur|Korei
Jajpur|Jajpur|Bari
Jajpur|Jajpur|Rasulpur
Jajpur|Jajpur|Sukinda
Jajpur|Jajpur|Badachana
Jajpur|Jajpur|Binjharpur
Jharsuguda|Jharsuguda|Jharsuguda
Jharsuguda|Jharsuguda|Lakhanpur
Jharsuguda|Jharsuguda|Kolabira
Jharsuguda|Jharsuguda|Laikera
Jharsuguda|Jharsuguda|Kirimira
Kalahandi|Bhawanipatna|Bhawanipatna
Kalahandi|Bhawanipatna|Karlamunda
Kalahandi|Bhawanipatna|Kesinga
Kalahandi|Bhawanipatna|Lanjigarh
Kalahandi|Bhawanipatna|M. Rampur
Kalahandi|Bhawanipatna|Narla
Kalahandi|Bhawanipatna|T. Rampur
Kalahandi|Bhawanipatna|Dharmagarh
Kalahandi|Bhawanipatna|Junagarh
Kalahandi|Bhawanipatna|Jaipatna
Kalahandi|Bhawanipatna|Koksara
Kalahandi|Bhawanipatna|Kalampur
Kalahandi|Bhawanipatna|Golamunda
Kendrapara|Kendrapara|Kendrapara
Kendrapara|Kendrapara|Derabish
Kendrapara|Kendrapara|Marsaghai
Kendrapara|Kendrapara|Mahakalpada
Kendrapara|Kendrapara|Garadpur
Kendrapara|Aul|Aul
Kendrapara|Aul|Pattamundai
Kendrapara|Aul|Rajkanika
Kendrapara|Aul|Rajnagar
Keonjhar|Anandpur|Anandpur
Keonjhar|Anandpur|Ghasipur
Keonjhar|Anandpur|Hatadihi
Keonjhar|Anandpur|Jhumpura
Keonjhar|Anandpur|Telkoi
Keonjhar|Champua|Champua
Keonjhar|Champua|Saharpada
Keonjhar|Champua|Ghatagaon
Keonjhar|Champua|Patna
Keonjhar|Keonjhar|Keonjhar Gada
Keonjhar|Keonjhar|Joda
Keonjhar|Keonjhar|Harichandanpur
Keonjhar|Keonjhar|Bansapal
Khurda|Bhubaneswar|Balianta
Khurda|Bhubaneswar|Balipatna
Khurda|Bhubaneswar|Bhubaneswar
Khurda|Bhubaneswar|Jatni
Khurda|Bhubaneswar|Banapur
Khurda|Khurda|Begunia
Khurda|Khurda|Bolgarh
Khurda|Khurda|Chilika
Khurda|Khurda|Tangi
Khurda|Khurda|Khurda
Koraput|Jeypore|Boipariguda
Koraput|Jeypore|Boriguma
Koraput|Jeypore|Jeypore
Koraput|Jeypore|Kotpad
Koraput|Jeypore|Kundura
Koraput|Koraput|Bandhugaon
Koraput|Koraput|Dasmantapur
Koraput|Koraput|Koraput
Koraput|Koraput|Lamataput
Koraput|Koraput|Laxmipur
Koraput|Koraput|Nandapur
Koraput|Koraput|Narayanpatna
Koraput|Koraput|Potangi
Koraput|Koraput|Similiguda
Malkangiri|Malkangiri|Malkangiri
Malkangiri|Malkangiri|Korakunda
Malkangiri|Malkangiri|Kalimela
Malkangiri|Malkangiri|Khairput
Malkangiri|Malkangiri|Podia
Malkangiri|Malkangiri|Kudumulguma
Malkangiri|Malkangiri|Mathili
Mayurbhanj|Bamanghati|Bahalda
Mayurbhanj|Bamanghati|Bijatala
Mayurbhanj|Bamanghati|Bisoi
Mayurbhanj|Bamanghati|Jamuda
Mayurbhanj|Bamanghati|Rairangpur
Mayurbhanj|Bamanghati|Tiring
Mayurbhanj|Bamanghati|Kusumi
Mayurbhanj|Baripada|Baripada
Mayurbhanj|Baripada|Kuliana
Mayurbhanj|Baripada|Suliapada
Mayurbhanj|Baripada|Rasgovindpur
Mayurbhanj|Baripada|Morada
Mayurbhanj|Baripada|Samakhunta
Mayurbhanj|Baripada|Badasahi
Mayurbhanj|Baripada|Bangiriposi
Mayurbhanj|Baripada|Betanati
Mayurbhanj|Baripada|Sarskana
Mayurbhanj|Baripada|Udala
Mayurbhanj|Baripada|Kaptipada
Mayurbhanj|Baripada|Khunta
Mayurbhanj|Baripada|Gopabandhunagar
Mayurbhanj|Baripada|Karanjia
Mayurbhanj|Baripada|Thakurmunda
Mayurbhanj|Baripada|Jashipur
Mayurbhanj|Baripada|Sukruli
Mayurbhanj|Baripada|Raruan
Nuapada|Nuapada|Nawapara
Nuapada|Nuapada|Boden
Nuapada|Nuapada|Khariar
Nuapada|Nuapada|Komna
Nuapada|Nuapada|Sinapalli
Nawarangpur|Nawarangpur|Nawarangpur
Nawarangpur|Nawarangpur|Umarkote
Nawarangpur|Nawarangpur|Chandahandi
Nawarangpur|Nawarangpur|Dabugaon
Nawarangpur|Nawarangpur|Jharigaon
Nawarangpur|Nawarangpur|Kosagumunda
Nawarangpur|Nawarangpur|Nandahandi
Nawarangpur|Nawarangpur|Papadahandi
Nawarangpur|Nawarangpur|Tentulikhunti
Nawarangpur|Nawarangpur|Raigarh
Nayagarh|Nayagarh|Nayagarh
Nayagarh|Nayagarh|Ranapur
Nayagarh|Nayagarh|Odagaon
Nayagarh|Nayagarh|Bhapur
Nayagarh|Nayagarh|Daspalla
Nayagarh|Nayagarh|Gania
Nayagarh|Nayagarh|Khandapara
Nayagarh|Nayagarh|Nuagaon
Kondhamal|Baliguda|Daringbadi
Kondhamal|Baliguda|G.Udayagiri
Kondhamal|Baliguda|Baliguda
Kondhamal|Baliguda|Chakapada
Kondhamal|Baliguda|Tikabali
Kondhamal|Baliguda|Tumudibandh
Kondhamal|Kondhamal|Nuagaon
Kondhamal|Kondhamal|Kotagad
Kondhamal|Kondhamal|Raikia
Kondhamal|Kondhamal|Khajuripada
Kondhamal|Kondhamal|Phiringia
Kondhamal|Kondhamal|Phulbani
Puri|Puri|Astaranga
Puri|Puri|Brahmagiri
Puri|Puri|Delanga
Puri|Puri|Gop
Puri|Puri|Kakatpur
Puri|Puri|Kanas
Puri|Puri|Krushnaprasad
Puri|Puri|Nimapara
Puri|Puri|Puri Sadar
Puri|Puri|Pipili
Puri|Puri|Satyabadi
Rayagada|Gunupur|Gudari
Rayagada|Gunupur|Gunupur
Rayagada|Gunupur|Bisamcuttack
Rayagada|Gunupur|Padmapur
Rayagada|Gunupur|Ramanguda
Rayagada|Gunupur|Kolnara
Rayagada|Rayagada|Rayagada
Rayagada|Rayagada|Chandrapur
Rayagada|Rayagada|Kasipur
Rayagada|Rayagada|Muniguda
Rayagada|Rayagada|K. Singhpur
Sambalpur|Kuchinda|Jamankira
Sambalpur|Kuchinda|Kuchinda
Sambalpur|Kuchinda|Naktideuli
Sambalpur|Rairakhol|Rairakhol
Sambalpur|Rairakhol|Jujumora
Sambalpur|Rairakhol|Maneswar
Sambalpur|Sambalpur|Bamra
Sambalpur|Sambalpur|Dhankhanda
Sambalpur|Sambalpur|Rengali
Subarnapur|Birmaharajpur|Biramaharajpur
Subarnapur|Birmaharajpur|Ulunda
Subarnapur|Birmaharajpur|Dunguripalli
Subarnapur|Sonepur|Sonepur
Subarnapur|Sonepur|Tarava
Subarnapur|Sonepur|Binika
Sundergarh|Bonei|Lephripara
Sundergarh|Bonei|Hemgiri
Sundergarh|Bonei|Gurundia
Sundergarh|Bonei|Koira
Sundergarh|Bonei|Bisra
Sundergarh|Sundergarh|Sundergarh
Sundergarh|Sundergarh|Rajgangpur
Sundergarh|Sundergarh|Kutra
Sundergarh|Sundergarh|Badagaon
Sundergarh|Sundergarh|Tangurpalli
Sundergarh|Sundergarh|Bonsigarh
Sundergarh|Sundergarh|Subdega
Sundergarh|Rourkela|Lahunipada
Sundergarh|Rourkela|Kuanramunda
Sundergarh|Rourkela|Lathikata
Sundergarh|Rourkela|Balisankara
Sundergarh|Rourkela|Nuagaon"""

ORA_TO_PORTAL = {"Khurda": "Khordha", "Sundergarh": "Sundargarh", "Nawarangpur": "Nabarangpur",
                 "Kondhamal": "Kandhamal", "Jagatsinghpur": "Jagatsinghapur"}
LOW_CONFIDENCE_SUBDIV = {"Gajapati", "Keonjhar", "Mayurbhanj", "Sambalpur", "Sundargarh"}

# district (as in SEC list) | ULB name (SEC spelling) | type
ULBS_SEC = """Angul|Angul|Municipality
Angul|Athamallik|NAC
Angul|Talcher|Municipality
Balangir|Balangir|Municipality
Balangir|Kantabanjhi|NAC
Balangir|Patnagarh|NAC
Balangir|Tusura|NAC
Balangir|Titilagarh|Municipality
Balasore|Balasore|Municipality
Balasore|Jaleswar|Municipality
Balasore|Soro|Municipality
Balasore|Nilagiri|NAC
Balasore|Remuna|NAC
Baragarh|Baragarh|Municipality
Baragarh|Padampur|NAC
Baragarh|Barpalli|NAC
Baragarh|Bijepur|NAC
Bhadrak|Bhadrak|Municipality
Bhadrak|Basudevpur|Municipality
Bhadrak|Chandbali|NAC
Bhadrak|Dhamnagar|NAC
Boudh|Boudhgarh|NAC
Cuttack|Athagarh|NAC
Cuttack|Banki|NAC
Cuttack|Choudwar|Municipality
Deogarh|Deogarh|Municipality
Dhenkanal|Bhuban|NAC
Dhenkanal|Dhenkanal|Municipality
Dhenkanal|Kamakhyanagar|NAC
Gajapati|Paralakhemundi|Municipality
Gajapati|Kasinagar|NAC
Ganjam|Aska|NAC
Ganjam|Belaguntha|NAC
Ganjam|Bhanjanagar|NAC
Ganjam|Buguda|NAC
Ganjam|Chatrapur|NAC
Ganjam|Chikiti|NAC
Ganjam|Digapahandi|NAC
Ganjam|Ganjam|NAC
Ganjam|Gopalpur|NAC
Ganjam|Hinjilicut|Municipality
Ganjam|Kavisuryanagar|NAC
Ganjam|Khallikot|NAC
Ganjam|Kodala|NAC
Ganjam|Polsora|NAC
Ganjam|Purusottampur|NAC
Ganjam|Rambha|NAC
Ganjam|Soroda|NAC
Jagatsinghpur|Jagatsinghpur|Municipality
Jagatsinghpur|Paradeep|Municipality
Jajpur|Jajpur|Municipality
Jajpur|Vyasanagar|Municipality
Jharsuguda|Belpahar|Municipality
Jharsuguda|Brajarajnagar|Municipality
Jharsuguda|Jharsuguda|Municipality
Kalahandi|Bhawanipatna|Municipality
Kalahandi|Junagarh|NAC
Kalahandi|Dharamgarh|NAC
Kalahandi|Kesinga|NAC
Kendrapara|Kendrapara|Municipality
Kendrapara|Pattamundai|Municipality
Keonjhar|Anandapur|Municipality
Keonjhar|Barbil|Municipality
Keonjhar|Joda|Municipality
Keonjhar|Champua|NAC
Keonjhar|Keonjhorgarh|Municipality
Khurda|Balugaon|NAC
Khurda|Banpur|NAC
Khurda|Jatni|Municipality
Khurda|Khurda|Municipality
Koraput|Jaypore|Municipality
Koraput|Koraput|Municipality
Koraput|Kotpad|NAC
Koraput|Sunabedha|Municipality
Malkangiri|Balimela|NAC
Malkangiri|Malkangiri|Municipality
Mayurbhanj|Baripada|Municipality
Mayurbhanj|Karanjia|NAC
Mayurbhanj|Rairangpur|Municipality
Mayurbhanj|Udala|NAC
Nayagarh|Khandapara|NAC
Nayagarh|Ranpur|NAC
Nayagarh|Daspala|NAC
Nayagarh|Nayagarh|Municipality
Nowrangpur|Nowrangpur|Municipality
Nowrangpur|Umerkote|Municipality
Nuapara|Nuapada|NAC
Nuapara|Khariar|NAC
Nuapara|Khariar Road|NAC
Kandhamal|G. Udayagiri|NAC
Kandhamal|Balliguda|NAC
Kandhamal|Phulbani|Municipality
Puri|Konark|NAC
Puri|Nimapara|NAC
Puri|Pipili|NAC
Puri|Puri|Municipality
Rayagada|Gudari|NAC
Rayagada|Gunupur|Municipality
Rayagada|Raygada|Municipality
Sambalpur|Kuchinda|NAC
Sambalpur|Redhakhol|NAC
Subarnapur|Binika|NAC
Subarnapur|Sonepur|Municipality
Subarnapur|Tarva|NAC
Sundargarh|Biramitrapur|Municipality
Sundargarh|Rajgangpur|Municipality
Sundargarh|Sundargarh|Municipality"""

SEC_DISTRICT_TO_PORTAL = {"Baragarh": "Bargarh", "Khurda": "Khordha", "Nowrangpur": "Nabarangpur",
                          "Nuapara": "Nuapada", "Jagatsinghpur": "Jagatsinghapur"}

EXTRA_ULBS = [  # district (portal) | name | type | source
    ("Khordha", "Bhubaneswar", "Municipal Corporation", "Municipal Corporation (SEC 2022 list covers Municipalities/NACs only)"),
    ("Cuttack", "Cuttack", "Municipal Corporation", "Municipal Corporation (SEC 2022 list covers Municipalities/NACs only)"),
    ("Ganjam", "Berhampur", "Municipal Corporation", "Municipal Corporation (SEC 2022 list covers Municipalities/NACs only)"),
    ("Sambalpur", "Sambalpur", "Municipal Corporation", "Municipal Corporation (SEC 2022 list covers Municipalities/NACs only)"),
    ("Sundargarh", "Rourkela", "Municipal Corporation", "Municipal Corporation (SEC 2022 list covers Municipalities/NACs only)"),
    ("Nayagarh", "Odagaon", "NAC", "Named as excluded from 2022 ULB elections (Wikipedia, 2022 Odisha municipal elections)"),
]

# ULBs created/upgraded on 31 Dec 2025 (news reports; effective date given as 31 Dec 2025 or 1 Jan 2026)
NEW_ULBS_2025 = [  # district | name | type | parent block (if same-name block exists)
    ("Balangir", "Loisingha", "NAC", "Loisingha"),
    ("Jajpur", "Chandikhol", "NAC", ""),
    ("Mayurbhanj", "Jashipur", "NAC", "Jashipur"),
    ("Balasore", "Basta", "NAC", "Basta"),
]

# ULB spellings: SEC 2022 spelling -> alternative spelling seen in the Wikipedia list of ULBs
ULB_ALIASES = [
    ("Jaypore", "Jeypore"), ("Sunabedha", "Sunabeda"), ("Titilagarh", "Titlagarh"),
    ("Kantabanjhi", "Kantabanji"), ("Patnagarh", "Patnagad"), ("Baragarh", "Bargarh"),
    ("Padampur", "Padmapur"), ("Barpalli", "Barpali"), ("Boudhgarh", "Boudh"),
    ("Athagarh", "Athagada"), ("Kamakhyanagar", "Kamakshyanagar"), ("Kasinagar", "Kashinagara"),
    ("Kavisuryanagar", "Kabisuryanagar"), ("Khallikot", "Khallikote"), ("Polsora", "Polasara"),
    ("Purusottampur", "Purushottampur"), ("Soroda", "Sorada"), ("Vyasanagar", "Byasanagar"),
    ("Dharamgarh", "Dharmagada"), ("Junagarh", "Junagada"), ("Keonjhorgarh", "Keonjhar"),
    ("Jatni", "Jatani"), ("Khurda", "Khordha"), ("Raygada", "Rayagada"), ("Nowrangpur", "Nawarangpur"),
    ("Khariar", "Khadial"), ("Khariar Road", "Khadial Road"), ("Nimapara", "Nimapada"),
    ("Daspala", "Dashapalla"), ("Khandapara", "Khandapada"), ("Tarva", "Tarbha"),
    ("Chandbali", "Chandabali"), ("Berhampur", "Brahmapur"), ("Balliguda", "Baliguda"),
    ("Chatrapur", "Chhatrapur"),
]

# DISCOM electrical circles as named in Tata Power / trade-press releases on the takeovers.
# CESU circle list conflicts between sources (see README).
DISCOMS = [
    # predecessor, successor, takeover date, circles (as named in source)
    ("CESU", "TPCODL", "2020-06-01", ["Bhubaneswar Electrical Circle-I", "Bhubaneswar Electrical Circle-II",
                                       "Cuttack", "Paradip", "Dhenkanal"]),
    ("WESCO", "TPWODL", "2021-01-01", ["Rourkela", "Burla", "Bhawanipatna", "Bolangir", "Bargarh"]),
    ("SOUTHCO", "TPSODL", "2021-01-01", ["Ganjam City", "Berhampur", "Aksa", "Bhanjannagar", "Jeypore", "Rayagada"]),
    ("NESCO", "TPNODL", "2021-04-01", ["Balasore", "Bhadrak", "Baripada", "Jajpur", "Keonjhar"]),
]

# ILLUSTRATIVE circle -> district allocation for practice only (NOT official DISCOM boundaries).
CIRCLE_DISTRICTS = {
    "Bhubaneswar Electrical Circle-I": [("Khordha", 0.5)],
    "Bhubaneswar Electrical Circle-II": [("Khordha", 0.5), ("Puri", 1.0), ("Nayagarh", 1.0)],
    "Cuttack": [("Cuttack", 1.0)],
    "Paradip": [("Jagatsinghapur", 1.0), ("Kendrapara", 1.0)],
    "Dhenkanal": [("Dhenkanal", 1.0), ("Angul", 1.0)],
    "Rourkela": [("Sundargarh", 1.0)],
    "Burla": [("Sambalpur", 1.0), ("Jharsuguda", 1.0), ("Deogarh", 1.0)],
    "Bhawanipatna": [("Kalahandi", 1.0), ("Nuapada", 1.0)],
    "Bolangir": [("Balangir", 1.0), ("Subarnapur", 1.0), ("Boudh", 1.0)],
    "Bargarh": [("Bargarh", 1.0)],
    "Ganjam City": [("Ganjam", 0.35)],
    "Berhampur": [("Ganjam", 0.35), ("Gajapati", 1.0)],
    "Aksa": [("Ganjam", 0.15)],
    "Bhanjannagar": [("Ganjam", 0.15), ("Kandhamal", 1.0)],
    "Jeypore": [("Koraput", 1.0), ("Nabarangpur", 1.0), ("Malkangiri", 1.0)],
    "Rayagada": [("Rayagada", 1.0)],
    "Balasore": [("Balasore", 1.0)],
    "Bhadrak": [("Bhadrak", 1.0)],
    "Baripada": [("Mayurbhanj", 1.0)],
    "Jajpur": [("Jajpur", 1.0)],
    "Keonjhar": [("Keonjhar", 1.0)],
}
CIRCLE_ALIASES = [("Aksa", "Aska"), ("Bhanjannagar", "Bhanjanagar"), ("Bolangir", "Balangir")]

TOURIST_PLACES = [("Konark", "Puri"), ("Satapada", "Puri"), ("Barkul", "Khordha"), ("Gopalpur", "Ganjam"),
                  ("Tampara", "Ganjam"), ("Similipal", "Mayurbhanj"), ("Daringbadi", "Kandhamal"),
                  ("Hirakud", "Sambalpur")]
