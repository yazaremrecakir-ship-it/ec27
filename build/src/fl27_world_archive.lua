-- fl27_world_archive.lua v1.2 | by Emre Cakir
-- Background World League, Cup & Career Match Archive for FL 2027 / PES 2021 (Sider 7 + FL26 Mod Studio)
-- 100% Read-Only RAM scanner (no EXE hooks, zero crash/conflict risk).
-- Saves per-season snapshots to: SiderAddons\content\world-archive\
--   1) season_YYYY_YY.json  -> League standings, cup champions, finals (148 competitions)
--   2) matches_YYYY_YY.json -> Every played match (date, comp, home, away, score) for Career App import
-- Keys (when FL27 World Archive overlay is open):
--   [8] or [Numpad 8] or [F8] = Scan & Save Now
--   [9] or [Numpad 9]         = Auto-Save ON/OFF

local _m = { version = "1.2" }
local _ffi = ffi

if _ffi and not _ffi._fl27_wa11_cdef then
    _ffi.cdef[[
        void* _wa11_gmh(const char*) __asm__("GetModuleHandleA");
        void* _wa11_gcp(void) __asm__("GetCurrentProcess");
        int   _wa11_rpm(void*, const void*, void*, size_t, size_t*) __asm__("ReadProcessMemory");
        int   _wa11_mkdirA(const char*, void*) __asm__("CreateDirectoryA");
        int   _wa11_mkdirW(const uint16_t*, void*) __asm__("CreateDirectoryW");
        int   _wa11_mb2wc(unsigned int, unsigned long, const char*, int, uint16_t*, int) __asm__("MultiByteToWideChar");
    ]]
    _ffi._fl27_wa11_cdef = true
end

local _DB = {
[1]="Ireland",[2]="Northern Ireland",[3]="Scotland",[4]="Wales",[5]="England",[6]="Portugal",
[7]="Spain",[8]="France",[9]="Belgium",[10]="Netherlands",[11]="Switzerland",[12]="Italy",
[13]="Czech Republic",[14]="Germany",[15]="Denmark",[16]="Norway",[17]="Sweden",[18]="Finland",
[19]="Poland",[20]="Slovakia",[21]="Austria",[22]="Hungary",[23]="Slovenia",[24]="Croatia",
[26]="Romania",[27]="Bulgaria",[28]="Greece",[29]="Turkey",[30]="Ukraine",[31]="Russia",
[32]="Morocco",[33]="Tunisia",[34]="Egypt",[35]="Nigeria",[36]="Cameroon",[37]="South Africa",
[38]="Senegal",[39]="United States",[40]="Mexico",[41]="Jamaica",[42]="Costa Rica",[43]="Honduras",
[44]="Colombia",[45]="Brazil",[46]="Peru",[47]="Chile",[48]="Paraguay",[49]="Uruguay",
[50]="Argentina",[51]="Ecuador",[52]="Japan",[53]="South Korea",[54]="China",[55]="Iran",
[56]="Saudi Arabia",[57]="Australia",[59]="Latvia",[100]="Manchester United",[101]="Arsenal FC",[102]="Chelsea FC",
[103]="Liverpool FC",[104]="Leeds United",[105]="West Ham United",[106]="Newcastle United",[107]="Aston Villa FC",[108]="FC Barcelona",
[109]="Real Madrid CF",[110]="Valencia CF",[111]="Deportivo La Coruna",[112]="AS Monaco",[113]="Olympique Marseille",[114]="Paris Saint-Germain",
[116]="Ajax Amsterdam",[117]="Feyenoord Rotterdam",[118]="PSV Eindhoven",[119]="Inter Milan",[120]="Juventus FC",[121]="AC Milan",
[122]="SS Lazio",[123]="Parma Calcio",[124]="ACF Fiorentina",[125]="AS Roma",[126]="Borussia Dortmund",[127]="Bayern Munchen",
[128]="Bayer 04 Leverkusen",[129]="Hamburger SV",[130]="Galatasaray SK",[131]="Celtic FC",[132]="Rangers FC",[133]="Olympiakos Piraeus",
[134]="Dynamo Kyiv",[135]="Spartak Moskva",[136]="Vasco da Gama",[137]="SE Palmeiras",[138]="CA River Plate",[139]="CA Boca Juniors",
[140]="ML Default Europe",[146]="Kashima Antlers",[147]="Urawa Red Diamonds",[148]="JEF United Chiba",[149]="Kashiwa Reysol",[150]="FC Tokyo",
[151]="Tokyo Verdy",[152]="Yokohama F. Marinos",[153]="Shimizu S-Pulse",[155]="Nagoya Grampus",[156]="Kyoto Sanga",[157]="Gamba Osaka",
[158]="Vissel Kobe",[159]="Sanfrecce Hiroshima",[161]="Mito Hollyhock",[163]="Kawasaki Frontale",[168]="Cerezo Osaka",[169]="Avispa Fukuoka",
[172]="Atletico Madrid",[173]="Manchester City",[174]="RSC Anderlecht",[175]="AC Sparta Prague",[176]="Blackburn Rovers",[177]="Everton FC",
[178]="Fulham FC",[179]="Tottenham Hotspur",[180]="AJ Auxerre",[181]="Olympique Lyonnais",[182]="RC Lens",[184]="FC Schalke 04",
[185]="SV Werder Bremen",[186]="Bologna FC",[190]="Udinese Calcio",[191]="SL Benfica",[192]="FC Porto",[193]="Sporting CP",
[194]="Real Betis",[195]="Celta de Vigo",[196]="Real Sociedad",[197]="Fenerbahce SK",[198]="Panathinaikos FC",[199]="Zalgiris Vilnius",
[200]="Ceres Negros",[201]="Birmingham City",[202]="Bolton Wanderers",[203]="Charlton Athletic",[205]="Middlesbrough FC",[207]="Southampton FC",
[208]="Wolverhampton Wanderers",[211]="EA Guingamp",[212]="Le Mans FC",[213]="LOSC Lille",[215]="Montpellier HSC",[216]="FC Nantes",
[217]="OGC Nice",[218]="Stade Rennais FC",[219]="FC Sochaux-Montbeliard",[221]="Toulouse FC",[225]="Borussia Monchengladbach",[226]="Eintracht Frankfurt",
[227]="SC Freiburg",[231]="VfB Stuttgart",[234]="Atalanta BC",[235]="FC Empoli",[237]="Modena FC",[238]="Palermo FC",
[240]="UC Sampdoria",[242]="AZ Alkmaar",[243]="ADO Den Haag",[244]="FC Groningen",[245]="SC Heerenveen",[247]="NEC Nijmegen",
[250]="FC Twente",[251]="FC Utrecht",[255]="Willem II Tilburg",[256]="PEC Zwolle",[258]="Athletic Bilbao",[259]="RCD Espanyol",
[260]="Malaga CF",[261]="RCD Mallorca",[263]="CA Osasuna",[264]="Racing Santander",[265]="Sevilla FC",[266]="Real Valladolid",
[267]="Villarreal CF",[269]="Club Brugge KV",[270]="AEK Athens",[271]="Lokomotiv Moskva",[272]="FK Partizan",[273]="Besiktas JK",
[274]="Cruzeiro EC",[295]="Beijing Guoan",[297]="Qingdao Hainiu",[304]="Wuhan Three Towns",[314]="Chengdu Rongcheng",[317]="Ascoli Calcio",
[320]="Cagliari Calcio",[323]="Genoa CFC",[327]="SSC Napoli",[333]="Torino FC",[336]="Hellas Verona",[337]="LR Vicenza",
[338]="SC Cambuur",[344]="Excelsior Rotterdam",[345]="Fortuna Sittard",[346]="Go Ahead Eagles",[351]="Sparta Rotterdam",[352]="SC Telstar",
[357]="UD Almeria",[359]="Cordoba CF",[361]="Elche CF",[362]="Getafe CF",[363]="Sporting Gijon",[364]="UD Las Palmas",
[366]="Levante UD",[370]="Rayo Vallecano",[377]="Brighton & Hove Albion",[378]="Burnley FC",[379]="Cardiff City",[382]="Crystal Palace FC",
[383]="Derby County",[386]="Ipswich Town",[387]="Millwall FC",[388]="Norwich City",[389]="Nottingham Forest",[395]="Stoke City",
[396]="Sunderland AFC",[398]="Watford FC",[399]="West Bromwich Albion",[403]="Angers SCO",[407]="Clermont Foot 63",[412]="Stade Lavallois",
[413]="AC Le Havre",[414]="FC Lorient",[415]="AS Nancy Lorraine",[418]="AS Saint-Etienne",[420]="ESTAC Troyes",[436]="FSV Mainz 05",
[899]="Zamora FC",[900]="Rainmakers Classics",[901]="Fireblast Classics",[902]="Warmstorm Classics",[903]="Powerball Classics",[904]="Wildcats Classics",
[905]="Screambeem Classics",[906]="Meanmachine Classics",[907]="Predators Classics",[908]="Thunderstrike Classics",[909]="Monsters Classics",[910]="Titans Classics",
[1001]="Afghanistan",[1002]="Bahrain",[1003]="Bangladesh",[1006]="Cambodia",[1007]="Hong Kong",[1008]="India",
[1010]="Iraq",[1011]="Jordan",[1012]="North Korea",[1013]="Kuwait",[1015]="Lebanon",[1017]="Malaysia",
[1020]="Myanmar",[1021]="Nepal",[1022]="Oman",[1023]="Pakistan",[1025]="Philippines",[1026]="Qatar",
[1027]="Singapore",[1029]="Syria",[1031]="Thailand",[1032]="United Arab Emirates",[1033]="Vietnam",[1034]="Yemen",
[1036]="Tajikistan",[1040]="Algeria",[1041]="Angola",[1042]="Benin",[1044]="Burkina Faso",[1046]="Cabo Verde",
[1050]="Congo DR",[1051]="Cote D'Ivoire",[1056]="Gabon",[1058]="Ghana",[1059]="Guinea",[1061]="Kenya",
[1065]="Madagascar",[1067]="Mali",[1080]="Tanzania",[1081]="Togo",[1082]="Uganda",[1083]="Zambia",
[1084]="Zimbabwe",[1087]="Congo",[1099]="Canada",[1104]="El Salvador",[1107]="Guatemala",[1108]="Haiti",
[1113]="Panama",[1118]="Trinidad and Tobago",[1124]="Curacao",[1128]="Bolivia",[1129]="Venezuela",[1141]="New Zealand",
[1164]="Israel",[1165]="Albania",[1166]="Andorra",[1167]="Armenia",[1168]="Azerbaijan",[1169]="Belarus",
[1170]="Bosnia and Herzegovina",[1171]="Cyprus",[1172]="Estonia",[1173]="Faroe Islands",[1174]="Georgia",[1175]="Iceland",
[1176]="Kazakhstan",[1177]="Liechtenstein",[1178]="Lithuania",[1179]="Luxembourg",[1180]="North Macedonia",[1181]="Malta",
[1182]="Moldova",[1183]="San Marino",[1184]="Uzbekistan",[1195]="KRC Genk",[1196]="KAA Gent",[1197]="Standard Liege",
[1200]="KV Mechelen",[1203]="GNK Dinamo Zagreb",[1207]="FC Kobenhavn",[1208]="FC Nordsjaelland",[1212]="PAOK Thessaloniki",[1216]="FCSB",
[1217]="CSKA Moskva",[1218]="Zenit St. Petersburg",[1219]="Aberdeen FC",[1220]="Dundee United",[1221]="Heart of Midlothian",[1222]="Hibernian FC",
[1223]="FK Crvena Zvezda",[1230]="Genclerbirligi SK",[1232]="Shakhtar Donetsk",[1236]="Argentinos Juniors",[1237]="Racing Club",[1238]="Estudiantes de la Plata",
[1239]="Gimnasia La Plata",[1240]="CA Independiente",[1241]="Newell's Old Boys",[1242]="CA Rosario Central",[1243]="CA San Lorenzo",[1244]="CA Velez Sarsfield",
[1245]="Atletico Mineiro",[1246]="Botafogo",[1247]="SC Corinthians",[1248]="CR Flamengo",[1249]="Fluminense FC",[1250]="Gremio",
[1252]="SC Internacional",[1254]="Santos FC",[1255]="Sao Paulo FC",[1256]="CSD Colo Colo",[1257]="America de Cali",[1258]="Millonarios FC",
[1260]="Club Cerro Porteno",[1261]="Olimpia Asuncion",[1262]="Club Nacional",[1263]="CA Penarol",[1264]="Club America",[1265]="Cruz Azul",
[1327]="Queens Park Rangers",[1328]="Dijon FCO",[1329]="Stade Brestois",[1330]="Stade de Reims",[1348]="Al Shabab Club",[1349]="Al Ahli SFC",
[1350]="Al Ittihad Club",[1362]="Cesena FC",[1489]="Al Hilal SFC",[1550]="Serbia",[1551]="Montenegro",[1586]="RB Salzburg",
[1589]="Hull City",[1702]="Malmo FF",[1706]="FC Basel 1893",[1733]="HJK Helsinki",[1753]="Dinamo Moskva",[1756]="Legia Warszawa",
[1760]="Bristol City",[1765]="Granada CF",[1778]="CF Monterrey",[1782]="Tigres UANL",[1804]="Vitoria Sport Clube",[1832]="Brondby IF",
[1881]="Fagiano Okayama",[1902]="Al Ettifaq FC",[1907]="LDU Quito",[1909]="Swansea City",[1919]="US Sassuolo",[1922]="CA Huracan",
[1926]="Club Atletico Tigre",[1927]="CA Banfield",[1929]="Club Atletico Lanus",[1930]="Athletico Paranaense",[1931]="Coritiba FC",[1933]="Goias EC",
[1935]="Clube Nautico",[1936]="Sport Recife",[1937]="EC Vitoria",[1941]="Rubin Kazan",[1944]="CD Nacional",[1945]="Trabzonspor",
[1948]="Aris Thessaloniki",[1950]="BSC Young Boys",[1974]="Sporting Braga",[1976]="CS Maritimo",[1979]="Rio Ave FC",[1985]="Kilmarnock FC",
[1986]="Motherwell FC",[1987]="St. Mirren FC",[1995]="Istanbul Basaksehir FK",[2009]="Cercle Brugge",[2010]="RSC Charleroi",[2013]="KV Kortrijk",
[2019]="Zulte Waregem",[2020]="Asteras Tripolis",[2024]="APO Levadiakos",[2025]="OFI Crete",[2066]="AC Horsens",[2067]="Aarhus GF",
[2069]="FC Midtjylland",[2070]="Odense Boldklub",[2071]="Randers FC",[2078]="LASK Linz",[2081]="SK Sturm Graz",[2092]="FC RFS",
[2126]="Lech Poznan",[2185]="Omonia Nicosia",[2187]="Girona FC",[2191]="Universidad Catolica",[2192]="Audax Italiano",[2193]="Atletico Nacional",
[2194]="Cucuta Deportivo",[2195]="Boyaca Chico FC",[2198]="Club Libertad",[2208]="CD Everton",[2209]="Universidad de Chile",[2210]="Independiente Medellin",
[2215]="Universitario de Deportes",[2216]="Sporting Cristal",[2229]="FK Rostov",[2283]="Bolivar La Paz",[2284]="Once Caldas",[2285]="Junior FC",
[2287]="Club Alianza Lima",[2320]="Calcio Padova",[2361]="Deportes Tolima",[2365]="St. Johnstone FC",[2372]="Machida Zelvia",[2373]="V-Varen Nagasaki",
[2375]="Ferencvaros TC",[2380]="FC Arouca",[2383]="GD Estoril Praia",[2387]="Gil Vicente FC",[2388]="Moreirense FC",[2391]="CD Santa Clara",
[2450]="America Mineiro",[2451]="Atletico Goianiense",[2452]="Avai FC",[2453]="EC Bahia",[2454]="Ceara SC",[2459]="Red Bull Bragantino",
[2460]="Criciuma EC",[2465]="AA Ponte Preta",[2468]="Vila Nova FC",[2469]="ML Default Latinamerica",[2502]="The Strongest",[2506]="Clube de Regatas Brasil",
[2517]="SS Juve Stabia",[2523]="CE Sabadell FC",[2525]="HNK Hajduk Split",[2536]="Club Atletico Belgrano",[2538]="Club Atletico Union",[2541]="CD O'Higgins",
[2544]="Deportes La Serena",[2545]="Huachipato FC",[2546]="Union La Calera",[2548]="CD Palestino",[2551]="Universidad de Concepcion",[2553]="CD Cobresal",
[2555]="Volos NPS",[2556]="Panetolikos FC",[2559]="Atromitos Athens",[2576]="Al Fateh SC",[2577]="Al Nassr FC",[2580]="Al Taawoun FC",
[2618]="FK Krasnodar",[2621]="Dundee FC",[2625]="Kasimpasa SK",[2650]="Deportivo Cali",[2651]="Deportivo Pasto",[2653]="Rionegro Aguilas",
[2654]="Internacional de Bogota",[2657]="Independiente Santa Fe",[2658]="Barcelona SC",[2659]="Independiente Del Valle",[2696]="ML Default Asia",[2699]="CD Nublense",
[2707]="Coquimbo Unido",[2709]="Deportes Concepcion",[2717]="CA Aldosivi",[2719]="Atletico Tucuman",[2722]="Defensa y Justicia",[2726]="Independiente Rivadavia",
[2727]="Instituto AC Cordoba",[2730]="CA Sarmiento",[3095]="RAAL La Louviere",[4071]="AFC Bournemouth",[4082]="Academico Viseu",[4092]="Qingdao West Coast",
[4094]="Shanghai Port",[4108]="Chapecoense",[4123]="FC Metz",[4124]="FC Augsburg",[4126]="TSG 1899 Hoffenheim",[4137]="FC Koln",
[4140]="FC Union Berlin",[4141]="US Avellino",[4143]="Krylya Sovetov Samara",[4145]="Deportivo Alaves",[4146]="SD Eibar",[4147]="CD Tenerife",
[4148]="Chicago Fire FC",[4150]="Colorado Rapids",[4151]="Columbus Crew",[4152]="DC United",[4153]="FC Dallas",[4154]="Houston Dynamo FC",
[4155]="Los Angeles Galaxy",[4156]="CF Montreal",[4157]="New England Revolution",[4158]="New York RB",[4159]="Philadelphia Union",[4160]="Portland Timbers",
[4161]="Real Salt Lake",[4162]="San Jose Earthquakes",[4163]="Seattle Sounders",[4164]="Sporting Kansas City",[4165]="Toronto FC",[4166]="Vancouver Whitecaps",
[4168]="Shandong Taishan",[4180]="Brentford FC",[4183]="Coventry City",[4192]="Preston North End",[4194]="Sheffield United",[4201]="US Boulogne",
[4206]="USL Dunkerque",[4211]="Paris FC",[4212]="Red Star FC",[4213]="RC Strasbourg Alsace",[4218]="Carrarese Calcio",[4219]="Como 1907",
[4220]="US Cremonese",[4228]="FC Sudtirol",[4229]="Venezia FC",[4230]="Virtus Entella",[4232]="Benevento Calcio",[4233]="US Catanzaro",
[4234]="Frosinone Calcio",[4237]="US Lecce",[4241]="Pisa Sporting Club",[4247]="Burgos CF",[4249]="RC Celta Fortuna",[4260]="Real Oviedo",
[4272]="CD Leganes",[4276]="Sociedad B",[4302]="Albacete Balompie",[4308]="Cadiz CF",[4324]="SC Paderborn 07",[4326]="FK Qarabag",
[4344]="Slovan Bratislava",[4347]="FC Sheriff Tiraspol",[4355]="Ludogorets Razgrad",[4365]="Portsmouth FC",[4370]="Grenoble Foot 38",[4372]="Rodez AF",
[4377]="SS Arezzo",[4379]="Mantova 1911",[4395]="CD Castellon",[4914]="AC Monza",[4965]="FC Lugano",[4971]="The Old Boys",
[4988]="CD Eldense",[4995]="Central Cordoba SDE",[4997]="Gimnasia de Mendoza",[5010]="RB Leipzig",[5028]="FC Famalicao",[5046]="Club Atletico Talleres",
[5048]="Londrina EC",[5061]="New York City",[5062]="Orlando City",[5063]="Minnesota United FC",[5072]="St. Louis CITY SC",[5099]="Pau FC",
[5129]="World Selection",[5137]="EC Juventude",[5139]="Botafogo FC",[5142]="Cuiaba EC",[5143]="Fortaleza EC",[5145]="Clube do Remo",
[5168]="Chongqing Tonglianglong",[5171]="Henan FC",[5173]="Shanghai Shenhua",[5175]="Tianjin Jinmen Tiger",[5180]="Zhejiang FC",[5181]="Liaoning Tieren",
[5184]="Shenzhen Peng City",[5185]="Yunnan Yukun",[5189]="Slavia Prague",[5191]="Royal Antwerp FC",[5194]="Sint-Truiden VV",[5195]="SK Beveren",
[5196]="Akhmat Grozny",[5202]="Alanyaspor",[5203]="Goztepe SK",[5204]="Konyaspor",[5207]="Alianza FC",[5208]="Atletico Bucaramanga",
[5210]="Jaguares de Cordoba",[5217]="Oud-Heverlee Leuven",[5220]="Union Saint Gilloise",[5221]="KVC Westerlo",[5224]="Lyngby Boldklub",[5225]="Silkeborg IF",
[5226]="Sonderjyske Fodbold",[5237]="Viborg FF",[5242]="Molde FK",[5249]="Viking FK",[5253]="FK Bodo/Glimt",[5269]="Jagiellonia Bialystok",
[5288]="Rakow Czestochowa",[5295]="Baltika Kaliningrad",[5297]="Fakel Voronezh",[5300]="Rodina Moscow",[5301]="FC Orenburg",[5317]="Falkirk FC",
[5325]="IF Elfsborg",[5353]="Erzurumspor FK",[5354]="Caykur Rizespor",[5356]="Gaziantep FK",[5361]="Samsunspor",[5366]="Deportivo Riestra",
[5370]="Deportivo Pereira",[5371]="Fortaleza CEIF",[5373]="Llaneros FC",[5422]="Lommel SK",[5433]="Operario PR",[5439]="Gibraltar",
[5440]="Kosovo",[5454]="CA Platense",[5458]="SD Aucas",[5586]="Dalian Yingbo",[5624]="Lincoln City",[5633]="Casa Pia AC",
[5644]="FC Andorra",[5657]="CA Barracas Central",[5659]="Estudiantes de Rio Cuarto",[5685]="FC Annecy",[5736]="Atlanta United FC",[5737]="FC Cincinnati",
[5738]="Inter Miami CF",[5739]="Nashville SC",[5740]="Austin FC",[5741]="Los Angeles FC",[5750]="Indonesia",[5751]="Kyrgyzstan",
[5757]="Palestine",[5767]="Mirassol FC",[5768]="Gremio Novorizontino",[5820]="Eyupspor",[5821]="Kocaelispor",[5832]="Charlotte FC",
[5844]="Estrela da Amadora",[5845]="FC Alverca",[5895]="AD Ceuta FC",[5911]="Sao Bernardo FC",[5962]="Corum FK",[5973]="Athletic Club",
[5980]="Deportes Limache",[5987]="Somalia",[5988]="Laos",[6051]="Brunei Darussalam",[6061]="Botswana",[6069]="Wrexham AFC",
[6081]="Amed SK",[6084]="San Diego FC",[9000]="Al Hazem SC",[9001]="Pafos FC",[9002]="Al Riyadh SC",[9003]="Al Diriyah FC",
[9004]="NEOM SC",[9005]="Al Faisaly FC",[9006]="Abha Club",[9007]="Al Khaleej Club",[9008]="Iraklis Thessaloniki",[9009]="SV Elversberg",
[9010]="Al Kholood Club",[9011]="Sabah FK",[9012]="Al Qadsiah FC",[9014]="Al Fayha FC",[9015]="Dinamo Makhachkala",[9016]="Akron Tolyatti",
[9019]="Kalamata FC",[9020]="AE Kifisia",[9029]="El Ahly Cairo",[9030]="Wydad Casablanca",[9033]="Esperance Tunis",[65815]="Jeonbuk Hyundai Motors",
[66871]="Al Ain FC",[66877]="Sepahan SC",[66882]="Al Rayyan SC",[66895]="Pakhtakor Tashkent",[67024]="Al Gharafa SC",[67029]="Buriram United",
[67112]="Esteghlal FC",[67114]="Sydney FC",[68138]="Tractor FC",[69651]="Tampines Rovers",[69706]="Al Shorta SC",[69707]="Al Kuwait SC",
[69709]="Al Sadd SC",[69710]="Ulsan HD FC",[69714]="FC Nasaf Qarshi",[70477]="BG Pathum United",[70481]="PERSIB Bandung",[70484]="Johor Darul Ta'zim",
[70487]="Persepolis FC",[70490]="Al Wehdat SC",[70930]="True Bangkok United",[70937]="Port FC",[71134]="Lion City Sailors",[71135]="FC Istiqlol Dushanbe",
[71212]="Sharjah FC",[71448]="Daejeon Hana Citizen",[71450]="Gwangju FC",[71574]="Mohun Bagan Super Giant",[71576]="Al Hussein SC",[71577]="Selangor FC",
[71580]="Nam Dinh FC"
}

local _COMPS = {
  { id=1, kind="cup", cat="intl", name="FIFA Club World Cup", regs={1} },
  { id=2, kind="cup", cat="intl", name="UEFA Champions League", regs={2,3,4,256,257} },
  { id=3, kind="cup", cat="intl", name="UEFA Europa League", regs={5,6,188,258,259} },
  { id=4, kind="cup", cat="intl", name="UEFA Super Cup", regs={7} },
  { id=5, kind="cup", cat="intl", name="Copa Libertadores", regs={8,9,10} },
  { id=8, kind="cup", cat="intl", name="AFC Champions League", regs={15,16} },
  { id=9, kind="league", cat="uefa_fl27", name="Premier League", regs={17} },
  { id=10, kind="league", cat="uefa_fl27", name="Serie A TIM", regs={18} },
  { id=11, kind="league", cat="uefa_fl27", name="LaLiga", regs={19} },
  { id=12, kind="league", cat="uefa_fl27", name="Ligue 1", regs={20} },
  { id=13, kind="league", cat="uefa_fl27", name="Eredivisie", regs={21} },
  { id=14, kind="league", cat="uefa_fl27", name="Liga Portugal Betclic", regs={22} },
  { id=15, kind="cup", cat="dom_cups", name="FA Cup", regs={23} },
  { id=16, kind="cup", cat="dom_cups", name="Coppa Italia", regs={24} },
  { id=17, kind="cup", cat="dom_cups", name="Copa del Rey", regs={25} },
  { id=18, kind="cup", cat="dom_cups", name="Coupe de France", regs={26} },
  { id=19, kind="cup", cat="dom_cups", name="KNVB Cup", regs={27} },
  { id=20, kind="cup", cat="dom_cups", name="Ta\\u00e7a de Portugal", regs={28} },
  { id=21, kind="league", cat="world_fl27", name="Brasileir\\u00e3o S\\u00e9rie A", regs={29} },
  { id=22, kind="league", cat="world_fl27", name="Liga Profesional de F\\u00fatbol", regs={30} },
  { id=23, kind="league", cat="world_fl27", name="Liga de Primera", regs={67} },
  { id=24, kind="cup", cat="dom_cups", name="Copa do Brasil", regs={31} },
  { id=27, kind="cup", cat="intl", name="FIFA World Cup", regs={34,35} },
  { id=33, kind="cup", cat="intl", name="UEFA EURO", regs={41,42} },
  { id=34, kind="cup", cat="intl", name="Copa America", regs={43,104} },
  { id=35, kind="cup", cat="intl", name="AFC Asian Cup", regs={44,45} },
  { id=36, kind="cup", cat="intl", name="Africa Cup of Nations", regs={46} },
  { id=39, kind="league", cat="uefa_fl27", name="Bundesliga", regs={50} },
  { id=40, kind="league", cat="world_fl27", name="Major League Soccer", regs={51,166,167} },
  { id=41, kind="league", cat="world_fl27", name="J1 League", regs={52} },
  { id=42, kind="cup", cat="dom_cups", name="DFB Pokal", regs={53} },
  { id=43, kind="cup", cat="dom_cups", name="US Open Cup", regs={54} },
  { id=44, kind="cup", cat="dom_cups", name="The Emperor's Cup", regs={55} },
  { id=49, kind="cup", cat="dom_cups", name="Copa Argentina AXION", regs={59} },
  { id=56, kind="cup", cat="dom_cups", name="Copa Chile", regs={68} },
  { id=66, kind="league", cat="uefa_fl27", name="EFL Championship", regs={79} },
  { id=67, kind="league", cat="uefa_fl27", name="LaLiga 2", regs={80} },
  { id=68, kind="league", cat="uefa_fl27", name="Ligue 2 BKT", regs={81} },
  { id=69, kind="league", cat="uefa_fl27", name="Serie BKT", regs={82} },
  { id=73, kind="cup", cat="dom_cups", name="FA Community Shield", regs={86} },
  { id=74, kind="cup", cat="dom_cups", name="Supercopa de Espa\\u00f1a", regs={87} },
  { id=75, kind="cup", cat="dom_cups", name="Troph\\u00e9e des Champions", regs={88} },
  { id=76, kind="cup", cat="dom_cups", name="Supercoppa Italiana", regs={89} },
  { id=77, kind="cup", cat="dom_cups", name="Johan Cruyff Shield", regs={90} },
  { id=78, kind="cup", cat="dom_cups", name="Superta\\u00e7a C\\u00e2ndido de Oliveira", regs={91} },
  { id=79, kind="cup", cat="dom_cups", name="Supercopa Argentina", regs={92} },
  { id=82, kind="cup", cat="dom_cups", name="DFL Supercup", regs={95} },
  { id=84, kind="cup", cat="dom_cups", name="Fuji Xerox Super Cup", regs={97} },
  { id=90, kind="league", cat="world_fl27", name="Brasileir\\u00e3o S\\u00e9rie B", regs={163} },
  { id=111, kind="league", cat="uefa_fl27", name="Jupiler Pro League", regs={115} },
  { id=112, kind="cup", cat="dom_cups", name="Belgian Croky Cup", regs={122} },
  { id=113, kind="cup", cat="dom_cups", name="Pro League Supercup", regs={128} },
  { id=114, kind="league", cat="uefa_fl27", name="Mir Russian Premier Liga", regs={116} },
  { id=115, kind="cup", cat="dom_cups", name="Russian Cup", regs={123} },
  { id=116, kind="cup", cat="dom_cups", name="Russian Supercup", regs={129} },
  { id=117, kind="league", cat="uefa_fl27", name="Super League Greece", regs={117} },
  { id=118, kind="cup", cat="dom_cups", name="Kypello Elladas", regs={124} },
  { id=119, kind="league", cat="uefa_fl27", name="Trendyol S\\u00fcper Lig", regs={118} },
  { id=120, kind="cup", cat="dom_cups", name="Turkish Cup", regs={125} },
  { id=121, kind="cup", cat="dom_cups", name="TFF S\\u00fcper Kupa", regs={130} },
  { id=122, kind="league", cat="world_fl27", name="Liga BetPlay DIMAYOR", regs={119,160,161,168,169} },
  { id=123, kind="cup", cat="dom_cups", name="Copa BetPlay Dimayor", regs={126} },
  { id=124, kind="cup", cat="dom_cups", name="Superliga BetPlay", regs={131} },
  { id=125, kind="league", cat="world_fl27", name="CFA Super League", regs={120} },
  { id=126, kind="cup", cat="dom_cups", name="Chinese FA Cup", regs={127} },
  { id=127, kind="cup", cat="dom_cups", name="Chinese FA Super Cup", regs={132} },
  { id=128, kind="league", cat="uefa_fl27", name="3F Superliga", regs={141,147,148,149,150,151,175} },
  { id=129, kind="cup", cat="dom_cups", name="Danish Cup", regs={142} },
  { id=137, kind="league", cat="uefa_fl27", name="Scottish Premiership", regs={133,134,135,136} },
  { id=138, kind="cup", cat="dom_cups", name="Scottish Cup", regs={137} },
  { id=139, kind="league", cat="world_fl27", name="Saudi Pro League", regs={162} },
  { id=140, kind="cup", cat="dom_cups", name="King's Cup", regs={164} },
  { id=141, kind="cup", cat="dom_cups", name="Saudi Super Cup", regs={165} },
  { id=174, kind="cup", cat="intl", name="UEFA Conference League", regs={186,187,189,260,261} },
  { id=512, kind="cup", cat="intl", name="Copa Sudamericana", regs={614,621,622,630} },
  { id=521, kind="cup", cat="intl", name="Recopa Sudamericana", regs={628} },
  { id=515, kind="cup", cat="intl", name="AFC Champions League Two", regs={619,620} },
  { id=513, kind="cup", cat="intl", name="CAF Champions League", regs={615,616,705} },
  { id=514, kind="cup", cat="intl", name="CAF Confederation Cup", regs={617,618,706} },
  { id=520, kind="cup", cat="intl", name="CAF Super Cup", regs={627} },
  { id=517, kind="cup", cat="intl", name="CONCACAF Champions Cup", regs={623,707} },
  { id=518, kind="cup", cat="intl", name="OFC Champions League", regs={624,703,708} },
  { id=239, kind="league", cat="uefa_new", name="Swiss Super League", regs={249,916,917,918} },
  { id=240, kind="league", cat="uefa_new", name="Nik\\u00e9 liga", regs={246,913,914,915} },
  { id=242, kind="league", cat="uefa_new", name="SuperLiga Srbije", regs={245,910,911,912} },
  { id=243, kind="league", cat="uefa_new", name="Liga 2 Rom\\u00e2nia", regs={410,906,907,908,909} },
  { id=244, kind="league", cat="uefa_new", name="SuperLiga Rom\\u00e2niei", regs={244,903,904,905} },
  { id=245, kind="league", cat="uefa_new", name="\\u00d6sterreichische Bundesliga", regs={232,890,891,892} },
  { id=251, kind="league", cat="uefa_new", name="1. division", regs={363,900,901,902} },
  { id=253, kind="league", cat="uefa_new", name="Cypriot First Division", regs={236,897,898,899} },
  { id=254, kind="league", cat="uefa_new", name="Parva Liga", regs={234,893,894,895,896} },
  { id=265, kind="league", cat="uefa_new", name="EFL League One", regs={365} },
  { id=266, kind="league", cat="uefa_new", name="EFL League Two", regs={366} },
  { id=271, kind="league", cat="uefa_new", name="Veikkausliiga", regs={371} },
  { id=275, kind="league", cat="uefa_new", name="2. Bundesliga", regs={375} },
  { id=283, kind="league", cat="uefa_new", name="Super League 2", regs={383} },
  { id=286, kind="league", cat="uefa_new", name="Besta deild karla", regs={385} },
  { id=288, kind="league", cat="uefa_new", name="League of Ireland Premier Division", regs={239} },
  { id=290, kind="league", cat="uefa_new", name="Azerbaijan Premier League", regs={233} },
  { id=295, kind="league", cat="uefa_new", name="Kazakhstan Premier League", regs={392} },
  { id=297, kind="league", cat="uefa_new", name="Virsl\\u012bga", regs={394} },
  { id=302, kind="league", cat="uefa_new", name="Super Liga Moldova", regs={241} },
  { id=304, kind="league", cat="uefa_new", name="Eerste Divisie", regs={400} },
  { id=305, kind="league", cat="uefa_new", name="Tweede Divisie", regs={401} },
  { id=307, kind="league", cat="uefa_new", name="2. Liga", regs={351} },
  { id=308, kind="league", cat="uefa_new", name="Eliteserien", regs={242} },
  { id=309, kind="league", cat="uefa_new", name="1. divisjon", regs={404} },
  { id=311, kind="league", cat="uefa_new", name="Ekstraklasa", regs={243} },
  { id=314, kind="league", cat="uefa_new", name="Liga Portugal 2", regs={408} },
  { id=318, kind="league", cat="uefa_new", name="Russian First League", regs={411} },
  { id=320, kind="league", cat="uefa_new", name="Scottish Championship", regs={413} },
  { id=326, kind="league", cat="uefa_new", name="PrvaLiga", regs={247} },
  { id=329, kind="league", cat="uefa_new", name="Allsvenskan", regs={248} },
  { id=330, kind="league", cat="uefa_new", name="Superettan", regs={419} },
  { id=335, kind="league", cat="uefa_new", name="TFF 1. Lig", regs={423} },
  { id=337, kind="league", cat="uefa_new", name="Ukrainian Premier League", regs={250} },
  { id=453, kind="cup", cat="dom_cups", name="\\u00d6FB-Cup", regs={555} },
  { id=454, kind="cup", cat="dom_cups", name="Azerbaijan Cup", regs={556} },
  { id=458, kind="cup", cat="dom_cups", name="Kupa na Bulgaria", regs={560} },
  { id=459, kind="cup", cat="dom_cups", name="Superkupa na Bulgaria", regs={561} },
  { id=461, kind="cup", cat="dom_cups", name="Kypello Kyprou", regs={563} },
  { id=462, kind="cup", cat="dom_cups", name="Cypriot Super Cup", regs={564} },
  { id=468, kind="cup", cat="dom_cups", name="Suomen Cup", regs={570} },
  { id=474, kind="cup", cat="dom_cups", name="Icelandic Cup", regs={576} },
  { id=475, kind="cup", cat="dom_cups", name="Icelandic Super Cup", regs={577} },
  { id=476, kind="cup", cat="dom_cups", name="FAI Cup", regs={578} },
  { id=477, kind="cup", cat="dom_cups", name="President of Ireland's Cup", regs={579} },
  { id=480, kind="cup", cat="dom_cups", name="Kazakhstan Cup", regs={582} },
  { id=481, kind="cup", cat="dom_cups", name="Kazakhstan Super Cup", regs={583} },
  { id=484, kind="cup", cat="dom_cups", name="Latvian Cup", regs={586} },
  { id=490, kind="cup", cat="dom_cups", name="Moldovan Cup", regs={592} },
  { id=491, kind="cup", cat="dom_cups", name="Moldovan Super Cup", regs={593} },
  { id=495, kind="cup", cat="dom_cups", name="Norwegian Cup", regs={597} },
  { id=496, kind="cup", cat="dom_cups", name="Puchar Polski", regs={598} },
  { id=497, kind="cup", cat="dom_cups", name="Superpuchar Polski", regs={599} },
  { id=498, kind="cup", cat="dom_cups", name="Cupa Rom\\u00e2niei", regs={600} },
  { id=499, kind="cup", cat="dom_cups", name="Supercupa Rom\\u00e2niei", regs={601} },
  { id=502, kind="cup", cat="dom_cups", name="Kup Srbije", regs={604} },
  { id=503, kind="cup", cat="dom_cups", name="Slovnaft Cup", regs={605} },
  { id=504, kind="cup", cat="dom_cups", name="Pokal Slovenije", regs={606} },
  { id=505, kind="cup", cat="dom_cups", name="Svenska Cupen", regs={607} },
  { id=506, kind="cup", cat="dom_cups", name="Schweizer Cup", regs={608} },
  { id=507, kind="cup", cat="dom_cups", name="Ukrainian Cup", regs={609} },
  { id=508, kind="cup", cat="dom_cups", name="Ukrainian Super Cup", regs={610} },
  { id=510, kind="cup", cat="dom_cups", name="Supercopa do Brasil", regs={612} },
  { id=511, kind="cup", cat="dom_cups", name="Supercopa de Chile", regs={613} },
  { id=547, kind="league", cat="uefa_new", name="2. SNL", regs={432} },
  { id=770, kind="cup", cat="dom_cups", name="EFL Cup (Carabao Cup)", regs={712} },
}

local _REG_TO_COMP = {}
for _, c in ipairs(_COMPS) do
    for _, r in ipairs(c.regs) do
        _REG_TO_COMP[r] = c
    end
end

local _K = {
    evs = 596, evm = 13000, trc = 0x690,
    b = {
        { n = "CPY",   g = 21719648, d = "\072\139\005\169\243\036\002\195" },
        { n = "Steam", g = 21742928, d = "\072\139\005\233\124\037\002\195" },
    },
    l = {
        n = { dt = 0x1642A1C, ev = 0xE9FF08,  tm = 0xADF4BC,  nt = 0xD0BCEC,  mt = 2400, mev = 13000, dyn = false },
        c = { dt = 0x19115E4, ev = 0x1F7CF10, tm = 0x193F170, nt = 0x4877320, mt = 2400, mev = 13000, dyn = false },
    },
}

local _S = {
    sd = "", out_dir = "", bs = 0, bd = nil, ly = nil, eb = nil,
    tn = {}, tmb = nil, tml = false, tm_st = 0,
    auto = true, last_ts = 0, last_season = "", last_date = "",
    last_file = "", last_comps = 0, last_played = 0, last_done = 0,
    status = "Ready (in Master League press [8], [Numpad 8] or [F8])",
}

local _MD = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334 }
local function _sday(m, d)
    if not m or m < 1 or m > 12 then return 0 end
    local doy = (_MD[m] or 0) + (d or 0)
    if m >= 7 then return doy - 181 else return doy + 184 end
end

local function _r16(s, o) local a, b = s:byte(o, o + 1); if not a then return 0 end; return a + b * 256 end
local function _r32(s, o) local a, b, c, d = s:byte(o, o + 3); if not a then return 0 end; return a + b * 256 + c * 65536 + d * 16777216 end
local function _i32(s, o) local v = _r32(s, o); if v >= 2147483648 then v = v - 4294967296 end; return v end
local function _r64(s, o) return _r32(s, o) + _r32(s, o + 4) * 4294967296 end

local function _rm(ad, ln)
    if not _ffi or not ad or ad < 0x10000 then return nil end
    local bf, gt = _ffi.new("uint8_t[?]", ln), _ffi.new("size_t[1]")
    if _ffi.C._wa11_rpm(_ffi.C._wa11_gcp(), _ffi.cast("const void*", ad), bf, ln, gt) == 0 then return nil end
    if tonumber(gt[0]) < ln then return nil end
    return _ffi.string(bf, ln)
end

local function _rp(ad)
    local s = _rm(ad, 8); if not s then return nil end
    local v = _r64(s, 1); if v < 0x10000 or v > 0x7FFFFFFFFFFF then return nil end
    return v
end

local function _mkdir(path)
    if not _ffi or not path or path == "" then return end
    local n = _ffi.C._wa11_mb2wc(65001, 0, path, -1, nil, 0)
    if n > 0 then
        local w = _ffi.new("uint16_t[?]", n)
        _ffi.C._wa11_mb2wc(65001, 0, path, -1, w, n)
        _ffi.C._wa11_mkdirW(w, nil)
    end
    _ffi.C._wa11_mkdirA(path, nil)
end

local function _dt(rw)
    if rw == 4294967295 or rw == 0 then return nil end
    local t = math.floor(rw / 16384)
    if t > 0 and t < 262144 then return t end
    return nil
end

local function _cn(nm)
    if not nm then return "" end
    local s = nm:gsub("%s*%(%s*%u%u%s*%)%s*$", ""):gsub("^%(%s*%u%u%u%s*%)%s*", "")
    return s ~= "" and s or nm
end

local function _tn(id)
    local nm = _DB[id] or _S.tn[id]
    if nm and nm ~= "" then return nm end
    return "Club " .. tostring(id)
end

local function _jstr(s)
    if not s then return '""' end
    local out = s:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\r', ''):gsub('\n', ' ')
    out = out:gsub('[%z\1-\31]', '')
    return '"' .. out .. '"'
end

local function _jraw(s)
    if not s then return '""' end
    return '"' .. s .. '"'
end

local function _detect_layout()
    if not _S.bd or _S.bs == 0 then return end
    local function ru32(va) local b = _rm(va, 4); return b and _r32(b, 1) or nil end
    local d1, d2 = ru32(_S.bs + 0xAEDE84), ru32(_S.bs + 0xAED7B4)
    local ic = (d1 == 0x19115E4) or (d2 == 0x19115E4)
    if ic then
        _S.ly = _K.l.c
    elseif _S.bd.n == "CPY" and d2 and d2 > 0x1642A1C and d2 < 0x20000000 then
        local c_ev  = ru32(_S.bs + 0xB0BEDE)
        local c_tm  = ru32(_S.bs + 0x8E17D0)
        local c_ntm = ru32(_S.bs + 0xADEFDE)
        local c_mev = ru32(_S.bs + 0xB0BEC7)
        if c_ev and c_tm and c_ntm and c_ev > 0xE9FF08 and c_ev < 0x20000000 then
            local mev = (c_mev and c_mev >= 13000 and c_mev <= 200000) and c_mev or 131000
            _S.ly = { dt = d2, ev = c_ev, tm = c_tm, nt = c_ntm, mt = 8000, mev = mev, dyn = true }
            return
        end
        _S.ly = _K.l.n
    else
        _S.ly = _K.l.n
    end
end

local function _st()
    if not _S.bd or _S.bs == 0 then return nil end
    local si = _S.bs + _S.bd.g
    local ins = _rm(si, 7); if not ins then return nil end
    local ow = _rp(si + 7 + _i32(ins, 4)); if not ow then return nil end
    return _rp(ow + 0x48)
end

local function _read_date(st)
    if not st then return 0, 0, 0 end
    local offs = {}
    if _S.ly and _S.ly.dt then offs[#offs + 1] = _S.ly.dt end
    offs[#offs + 1] = 0x19115E4
    offs[#offs + 1] = 0x1642A1C
    for _, o in ipairs(offs) do
        local db = _rm(st + o + 8, 4)
        if db then
            local y, m, d = _r16(db, 1), db:byte(3), db:byte(4)
            if y >= 2018 and y <= 2099 and m >= 1 and m <= 12 and d >= 1 and d <= 31 then
                return y, m, d
            end
        end
    end
    return 0, 0, 0
end

local function _probe_eb(addr)
    if not addr or addr < 0x100000 then return 0 end
    local spots = { 1, 100, 1000, 5000, 15000, 35000, 65000, 95000 }
    local best = 0
    for _, base_i in ipairs(spots) do
        local buf = _rm(addr + base_i * _K.evs, 16 * _K.evs)
        if buf then
            local h32, h16 = 0, 0
            for k = 0, 15 do
                local idx = base_i + k
                local of = k * _K.evs + 1
                if _r32(buf, of) == idx then h32 = h32 + 1 end
                if idx < 65536 and _r16(buf, of) == idx then h16 = h16 + 1 end
            end
            if h32 >= 4 and (h32 + 100) > best then best = h32 + 100 end
            if h16 >= 4 and h16 > best then best = h16 end
            if best >= 108 then return best end
        end
    end
    return best
end

local function _deb(st)
    local cands = {}
    if _S.eb and _S.eb > 0x100000 then cands[#cands + 1] = _S.eb end
    if st and _S.ly and _S.ly.ev then
        cands[#cands + 1] = st + _S.ly.ev
        local ptr = _rp(st + _S.ly.ev)
        if ptr then cands[#cands + 1] = ptr end
    end
    if st then
        cands[#cands + 1] = st + 0x1F7CF10
        cands[#cands + 1] = st + 0xE9FF08
    end
    local best_addr, best_sc = nil, 0
    for _, a in ipairs(cands) do
        local sc = _probe_eb(a)
        if sc > best_sc then best_addr, best_sc = a, sc end
    end
    if best_addr then _S.eb = best_addr; return best_addr end
    if st and _S.ly then _S.eb = st + _S.ly.ev; return _S.eb end
    return _S.eb
end

local function _valid_tname(nm)
    return nm and #nm >= 3 and #nm <= 68 and not nm:find("[%c]") and nm:match("[%a%d]") ~= nil
end

local function _probe_tm(addr)
    if not addr or addr < 0x100000 then return 0 end
    local hits = 0
    for _, bi in ipairs({ 0, 20, 80 }) do
        local ck = _rm(addr + bi * _K.trc, 10 * _K.trc)
        if ck then
            for i = 0, 9 do
                local bo = i * _K.trc + 1
                local ri = _r32(ck, bo + 8)
                if ri > 0 and ri ~= 4294967295 then
                    local nm = ck:sub(bo + 0x13C, bo + 0x13C + 69):match("^([^%z]+)")
                    if _valid_tname(nm) then hits = hits + 1 end
                end
            end
        end
    end
    return hits
end

local function _lrt(st)
    if not st or not _S.ly then return end
    if _S.tml and _S.tm_st == st then return end
    local cands = {}
    if _S.tmb and _S.tmb > 0x100000 then cands[#cands + 1] = _S.tmb end
    if _S.ly.tm then
        cands[#cands + 1] = st + _S.ly.tm
        local ptr = _rp(st + _S.ly.tm)
        if ptr then cands[#cands + 1] = ptr end
    end
    cands[#cands + 1] = st + 0x193F170
    cands[#cands + 1] = st + 0xADF4BC
    local tmb, best_h = nil, 0
    for _, a in ipairs(cands) do
        local h = _probe_tm(a)
        if h > best_h then tmb, best_h = a, h end
    end
    if not tmb or best_h < 4 then return end
    _S.tmb = tmb
    local plain_c, shift_c = 0, 0
    local sample = _rm(tmb, 80 * _K.trc)
    if sample then
        for i = 0, math.floor(#sample / _K.trc) - 1 do
            local bo = i * _K.trc + 1
            local ri = _r32(sample, bo + 8)
            local nm = sample:sub(bo + 0x13C, bo + 0x13C + 69):match("^([^%z]+)")
            if ri > 0 and ri ~= 4294967295 and _valid_tname(nm) then
                if ri >= 262144 then shift_c = shift_c + 1 else plain_c = plain_c + 1 end
            end
        end
    end
    local is_shifted = (shift_c > plain_c)
    local nb = _S.ly.nt and _rm(st + _S.ly.nt, 4) or nil
    local nt = nb and _r32(nb, 1) or 0
    local mx = (nt >= 500 and nt <= 16000) and nt or math.max(_S.ly.mt or 2400, 8000)
    local empty_chunks, seen_any = 0, false
    for si = 0, mx - 1, 300 do
        local ck = _rm(tmb + si * _K.trc, math.min(300, mx - si) * _K.trc)
        if not ck then break end
        local got_in = 0
        for i = 0, math.floor(#ck / _K.trc) - 1 do
            local bo = i * _K.trc + 1
            local ri = _r32(ck, bo + 8)
            if ri > 0 and ri ~= 4294967295 then
                local id = is_shifted and _dt(ri) or ((ri < 262144) and ri or _dt(ri))
                if id and id > 0 and id < 262144 then
                    local nm = ck:sub(bo + 0x13C, bo + 0x13C + 69):match("^([^%z]+)")
                    if nm and #nm >= 2 and not nm:find("[%c]") then
                        got_in = got_in + 1
                        if not _DB[id] then _S.tn[id] = _cn(nm) end
                    end
                end
            end
        end
        if got_in > 0 then seen_any = true; empty_chunks = 0
        elseif seen_any then
            empty_chunks = empty_chunks + 1
            if empty_chunks >= 3 then break end
        end
    end
    if seen_any then _S.tml = true; _S.tm_st = st end
end

local function _lfn()
    local ini = io.open(_S.sd .. "sider.ini", "r")
    if ini then
        local seen = {}
        for ln in ini:lines() do
            local rt = ln:match('^%s*cpk%.root%s*=%s*"([^"]+)"')
            if rt then
                rt = rt:gsub("/", "\\"):gsub("^%.\\", _S.sd)
                if not rt:match("^%a:\\") and not rt:match("^\\\\") then rt = _S.sd .. rt end
                if rt:sub(-1) ~= "\\" then rt = rt .. "\\" end
                local k = rt:lower()
                if not seen[k] then
                    seen[k] = true
                    local f = io.open(rt .. "common\\etc\\pesdb\\Team.bin", "rb")
                    if f then
                        local data = f:read("*a"); f:close()
                        local rec = 0x5FC
                        if data and #data >= rec and data:sub(4, 8) ~= "WESYS" then
                            for i = 0, math.floor(#data / rec) - 1 do
                                local of = i * rec + 1
                                local id = _r32(data, of + 0x08)
                                if id > 0 and id < 262144 and not _DB[id] and not _S.tn[id] then
                                    local nm = data:sub(of + 0x170, of + 0x170 + 63):match("^([^%z]+)")
                                    if nm and #nm >= 2 and not nm:find("[%c]") then _S.tn[id] = _cn(nm) end
                                end
                            end
                        end
                    end
                end
            end
        end
        ini:close()
    end
    for _, mp in ipairs({ _S.sd .. "content\\kit-server\\map.txt", _S.sd .. "content\\kits\\map.txt" }) do
        local f = io.open(mp, "r")
        if f then
            for ln in f:lines() do
                local ids, rn = ln:match('^%s*(%d+)%s*,%s*"?([^"\r\n]+)"?')
                if ids and rn then
                    local id = tonumber(ids)
                    if id and id > 0 and not _DB[id] and not _S.tn[id] then
                        local nm = (rn:match("[^\\/]+$") or rn):gsub("^%s+", ""):gsub("%s+$", "")
                        if nm ~= "" then _S.tn[id] = _cn(nm) end
                    end
                end
            end
            f:close()
        end
    end
end

local function _ensure_row(tb, id)
    local r = tb[id]
    if not r then
        r = { id = id, p = 0, w = 0, d = 0, l = 0, gf = 0, ga = 0, pts = 0 }
        tb[id] = r
    end
    return r
end

local function _add_res(tb, h, a, gh, ga)
    local rh, ra = _ensure_row(tb, h), _ensure_row(tb, a)
    rh.p = rh.p + 1; ra.p = ra.p + 1
    rh.gf = rh.gf + gh; rh.ga = rh.ga + ga
    ra.gf = ra.gf + ga; ra.ga = ra.ga + gh
    if gh > ga then rh.pts = rh.pts + 3; rh.w = rh.w + 1; ra.l = ra.l + 1
    elseif gh < ga then ra.pts = ra.pts + 3; ra.w = ra.w + 1; rh.l = rh.l + 1
    else rh.pts = rh.pts + 1; ra.pts = ra.pts + 1; rh.d = rh.d + 1; ra.d = ra.d + 1 end
end

local function _sort_table(tb)
    local ls = {}
    for _, r in pairs(tb) do
        r.gd = r.gf - r.ga
        ls[#ls + 1] = r
    end
    table.sort(ls, function(a, b)
        if a.pts ~= b.pts then return a.pts > b.pts end
        if a.gd ~= b.gd then return a.gd > b.gd end
        if a.gf ~= b.gf then return a.gf > b.gf end
        if a.w ~= b.w then return a.w > b.w end
        return a.id < b.id
    end)
    return ls
end

local function _season_info(y, m)
    local sy = (m >= 7) and y or (y - 1)
    local label = string.format("%d/%02d", sy, (sy + 1) % 100)
    local fname = string.format("season_%d_%02d.json", sy, (sy + 1) % 100)
    local mname = string.format("matches_%d_%02d.json", sy, (sy + 1) % 100)
    return label, fname, mname, sy
end

local function _fmt_date(sy, m, d)
    local yr = (m >= 7) and sy or (sy + 1)
    return string.format("%04d-%02d-%02d", yr, m or 1, d or 1)
end

local function _write_file(dir, fname, content)
    _mkdir(_S.sd .. "content")
    _mkdir(dir)
    local p1 = dir .. "\\" .. fname
    local f = io.open(p1, "wb")
    if f then
        f:write(content)
        f:close()
        return p1
    end
    local p2 = _S.sd .. fname
    local f2 = io.open(p2, "wb")
    if f2 then
        f2:write(content)
        f2:close()
        return p2
    end
    return nil
end

local function _scan_and_save(manual)
    local now = os.time()
    if not manual and (now - _S.last_ts) < 15 then return end
    if not _S.ly or not _S.ly.dyn then _detect_layout() end
    local st = _st()
    if not st then
        if manual then _S.status = "Master League memory not active yet (load a ML save first)" end
        return
    end
    local y, m, d = _read_date(st)
    if y == 0 then
        if manual then _S.status = "ML date unavailable (enter Master League menu first)" end
        return
    end
    local eb = _deb(st)
    if not eb then
        if manual then _S.status = "Event table not found in RAM" end
        return
    end
    _lrt(st)

    local season_lbl, fname, mname, sy = _season_info(y, m)
    local max_ev = (_S.ly and _S.ly.mev) or _K.evm
    local buckets = {}
    local all_played = {}
    local seen_clubs = {}
    local seen_comps = {}
    local total_valid, empty_chunks, ei_off = 0, 0, 0

    while ei_off < max_ev do
        local take = math.min(2048, max_ev - ei_off)
        local ch = _rm(eb + ei_off * _K.evs, take * _K.evs)
        if not ch and take > 256 then
            take = 256
            ch = _rm(eb + ei_off * _K.evs, take * _K.evs)
        end
        if not ch then break end
        local valid_in = 0
        for k = 0, take - 1 do
            local ei = ei_off + k
            local of = k * _K.evs + 1
            local id_chk = (ei >= 65536) and _r32(ch, of) or _r16(ch, of)
            if id_chk == ei then
                valid_in = valid_in + 1
                local pk = _r32(ch, of + 4)
                local ri = pk % 65536
                if ri > 0 then
                    local comp = _REG_TO_COMP[ri] or _REG_TO_COMP[ri % 1024]
                    if comp then
                        local h, a = _dt(_r32(ch, of + 20)), _dt(_r32(ch, of + 24))
                        if h and a then
                            local pl = (math.floor(pk / 1073741824) % 2) == 1
                            local mes, dia = ch:byte(of + 10) or 0, ch:byte(of + 11) or 0
                            local gh, ga = ch:byte(of + 28) or 0, ch:byte(of + 31) or 0
                            local bk = buckets[comp.id]
                            if not bk then
                                bk = { comp = comp, total = 0, played = 0, tb = {}, by_rid = {}, matches = {} }
                                buckets[comp.id] = bk
                            end
                            bk.total = bk.total + 1
                            if comp.kind == "league" then
                                _ensure_row(bk.tb, h)
                                _ensure_row(bk.tb, a)
                            end
                            if pl and gh < 50 and ga < 50 then
                                bk.played = bk.played + 1
                                seen_clubs[h] = true
                                seen_clubs[a] = true
                                seen_comps[comp.id] = comp
                                all_played[#all_played + 1] = {
                                    cid = comp.id, sd = _sday(mes, dia), eid = ei,
                                    m = mes, d = dia, h = h, a = a, gh = gh, ga = ga
                                }
                                if comp.kind == "league" then
                                    _add_res(bk.tb, h, a, gh, ga)
                                else
                                    local rtb = bk.by_rid[ri]
                                    if not rtb then rtb = { tb = {}, cnt = 0 }; bk.by_rid[ri] = rtb end
                                    rtb.cnt = rtb.cnt + 1
                                    _add_res(rtb.tb, h, a, gh, ga)
                                    bk.matches[#bk.matches + 1] = {
                                        eid = ei, rid = ri, m = mes, d = dia, sd = _sday(mes, dia),
                                        h = h, a = a, gh = gh, ga = ga
                                    }
                                end
                            end
                        end
                    end
                end
            end
        end
        total_valid = total_valid + valid_in
        ei_off = ei_off + take
        if total_valid > 0 then
            if valid_in == 0 then
                empty_chunks = empty_chunks + 1
                if ei_off >= _K.evm and empty_chunks >= 6 then break end
            else
                empty_chunks = 0
            end
        end
    end

    local gdate_str = string.format("%04d-%02d-%02d", y, m, d)
    local saved_str = os.date("%Y-%m-%d %H:%M:%S")
    local parts = {}
    parts[#parts + 1] = '{'
    parts[#parts + 1] = '"season":' .. _jstr(season_lbl) .. ','
    parts[#parts + 1] = '"game_date":' .. _jstr(gdate_str) .. ','
    parts[#parts + 1] = '"saved_at":' .. _jstr(saved_str) .. ','
    parts[#parts + 1] = '"competitions":['

    local c_count, p_sum, done_cnt = 0, 0, 0
    local first_c = true
    for _, comp in ipairs(_COMPS) do
        local bk = buckets[comp.id]
        if bk and bk.total > 0 then
            c_count = c_count + 1
            p_sum = p_sum + bk.played
            local done = (bk.played >= bk.total)
            if done then done_cnt = done_cnt + 1 end
            local status = done and "completed" or "in_progress"
            local champ, runner, final_score, final_date, needs_rev = "", "", "", "", false
            local tbl_list = nil
            local recent = nil

            if comp.kind == "league" then
                tbl_list = _sort_table(bk.tb)
                if bk.played > 0 and #tbl_list >= 1 then
                    champ = _tn(tbl_list[1].id)
                    if #tbl_list >= 2 then runner = _tn(tbl_list[2].id) end
                end
            else
                local best_rtb, best_cnt = nil, 0
                for _, rtb in pairs(bk.by_rid) do
                    local tc = 0; for _ in pairs(rtb.tb) do tc = tc + 1 end
                    if tc >= 16 and rtb.cnt >= 24 and rtb.cnt > best_cnt then
                        best_rtb, best_cnt = rtb, rtb.cnt
                    end
                end
                if best_rtb then tbl_list = _sort_table(best_rtb.tb) end

                if #bk.matches > 0 then
                    table.sort(bk.matches, function(x, y2)
                        if x.sd ~= y2.sd then return x.sd < y2.sd end
                        return x.eid < y2.eid
                    end)
                    local fm = bk.matches[#bk.matches]
                    if done or (bk.total == 1 and bk.played == 1) then
                        final_score = string.format("%d - %d", fm.gh, fm.ga)
                        final_date = _fmt_date(sy, fm.m, fm.d)
                        if fm.gh > fm.ga then
                            champ, runner = _tn(fm.h), _tn(fm.a)
                        elseif fm.ga > fm.gh then
                            champ, runner = _tn(fm.a), _tn(fm.h)
                        else
                            champ = _tn(fm.h) .. " / " .. _tn(fm.a) .. " (Penalties)"
                            runner = ""
                            needs_rev = true
                        end
                    end
                    recent = {}
                    local rstart = math.max(1, #bk.matches - 15)
                    for i = #bk.matches, rstart, -1 do
                        recent[#recent + 1] = bk.matches[i]
                    end
                end
            end

            if not first_c then parts[#parts + 1] = ',' end
            first_c = false
            local cp = {}
            cp[#cp + 1] = '{'
            cp[#cp + 1] = '"cid":' .. tostring(comp.id) .. ','
            cp[#cp + 1] = '"name":' .. _jraw(comp.name) .. ','
            cp[#cp + 1] = '"kind":' .. _jstr(comp.kind) .. ','
            cp[#cp + 1] = '"cat":' .. _jstr(comp.cat) .. ','
            cp[#cp + 1] = '"status":' .. _jstr(status) .. ','
            cp[#cp + 1] = '"total_matches":' .. tostring(bk.total) .. ','
            cp[#cp + 1] = '"played_matches":' .. tostring(bk.played) .. ','
            cp[#cp + 1] = '"champion":' .. _jstr(champ) .. ','
            cp[#cp + 1] = '"runner_up":' .. _jstr(runner) .. ','
            cp[#cp + 1] = '"final_score":' .. _jstr(final_score) .. ','
            cp[#cp + 1] = '"final_date":' .. _jstr(final_date) .. ','
            cp[#cp + 1] = '"needs_review":' .. (needs_rev and "true" or "false") .. ','

            cp[#cp + 1] = '"table":['
            if tbl_list then
                for i, r in ipairs(tbl_list) do
                    if i > 1 then cp[#cp + 1] = ',' end
                    cp[#cp + 1] = string.format('{"rank":%d,"id":%d,"club":%s,"p":%d,"w":%d,"d":%d,"l":%d,"gf":%d,"ga":%d,"gd":%d,"pts":%d}',
                        i, r.id, _jstr(_tn(r.id)), r.p, r.w, r.d, r.l, r.gf, r.ga, r.gd, r.pts)
                end
            end
            cp[#cp + 1] = '],'

            cp[#cp + 1] = '"matches":['
            if recent then
                for i, rm in ipairs(recent) do
                    if i > 1 then cp[#cp + 1] = ',' end
                    cp[#cp + 1] = string.format('{"date":%s,"home":%s,"away":%s,"hg":%d,"ag":%d}',
                        _jstr(_fmt_date(sy, rm.m, rm.d)), _jstr(_tn(rm.h)), _jstr(_tn(rm.a)), rm.gh, rm.ga)
                end
            end
            cp[#cp + 1] = ']}'
            parts[#parts + 1] = table.concat(cp)
        end
    end
    parts[#parts + 1] = ']}'

    table.sort(all_played, function(x, y2)
        if x.sd ~= y2.sd then return x.sd < y2.sd end
        return x.eid < y2.eid
    end)
    local mp = {}
    mp[#mp + 1] = '{"season":' .. _jstr(season_lbl) .. ',"game_date":' .. _jstr(gdate_str) .. ',"saved_at":' .. _jstr(saved_str) .. ',"clubs":{'
    local first_cl = true
    for cid_k in pairs(seen_clubs) do
        if not first_cl then mp[#mp + 1] = ',' end
        first_cl = false
        mp[#mp + 1] = '"' .. tostring(cid_k) .. '":' .. _jstr(_tn(cid_k))
    end
    mp[#mp + 1] = '},"comps":{'
    local first_cm = true
    for cm_id, cm_obj in pairs(seen_comps) do
        if not first_cm then mp[#mp + 1] = ',' end
        first_cm = false
        mp[#mp + 1] = '"' .. tostring(cm_id) .. '":{"name":' .. _jraw(cm_obj.name) .. ',"kind":' .. _jstr(cm_obj.kind) .. ',"cat":' .. _jstr(cm_obj.cat) .. '}'
    end
    mp[#mp + 1] = '},"matches":['
    for i, pm in ipairs(all_played) do
        if i > 1 then mp[#mp + 1] = ',' end
        mp[#mp + 1] = string.format('[%d,"%s",%d,%d,%d,%d]',
            pm.cid, _fmt_date(sy, pm.m, pm.d), pm.h, pm.a, pm.gh, pm.ga)
    end
    mp[#mp + 1] = ']}'

    local saved_season = _write_file(_S.out_dir, fname, table.concat(parts))
    local saved_matches = _write_file(_S.out_dir, mname, table.concat(mp))

    if saved_season then
        _S.last_ts = now
        _S.last_season = season_lbl
        _S.last_date = string.format("%02d.%02d.%04d", d, m, y)
        _S.last_file = saved_season
        _S.last_comps = c_count
        _S.last_played = p_sum
        _S.last_done = done_cnt
        _S.status = string.format("OK! Saved %s + %s (%d comps, %d played matches)", fname, saved_matches and mname or "NO-MATCHES", c_count, p_sum)
        log(string.format("[fl27_world_archive] %s -> %s", _S.status, saved_season))
    else
        _S.status = "ERROR: Cannot write to " .. _S.out_dir .. " or " .. _S.sd
        log("[fl27_world_archive] " .. _S.status)
    end
end

function _m.after_set_conditions(ctx)
    if _S.auto then _scan_and_save(false) end
end

function _m.context_reset(ctx)
    if _S.auto then _scan_and_save(false) end
end

function _m.overlay_on(ctx)
    local o = {}
    o[#o + 1] = string.format("FL27 World Archive v%s by Emre Cakir  |  Auto-Save: %s [9]  |  [8 / Num8 / F8] Scan & Save", _m.version, _S.auto and "ON" or "OFF")
    o[#o + 1] = "-----------------------------------------------------------------------------------------"
    o[#o + 1] = "Tracked: FL27 Stock Leagues/Cups + UEFA Mod Studio + Intl Cups (" .. tostring(#_COMPS) .. " comps + Match Log)"
    o[#o + 1] = "Season : " .. (_S.last_season ~= "" and (_S.last_season .. "  (ML Date: " .. _S.last_date .. ")") or "-")
    o[#o + 1] = "Status : " .. _S.status
    o[#o + 1] = "Folder : " .. (_S.last_file ~= "" and _S.last_file or _S.out_dir)
    return table.concat(o, "\n")
end

function _m.key_down(ctx, vk)
    if vk == 0x39 or vk == 0x69 then
        _S.auto = not _S.auto
    elseif vk == 0x38 or vk == 0x68 or vk == 0x77 then
        _S.status = "Scanning RAM..."
        _scan_and_save(true)
    end
end

function _m.init(ctx)
    if not _ffi then log("[fl27_world_archive] Global ffi unavailable (enable luajit.ext.enabled = 1)"); return end
    _S.sd = (ctx.sider_dir or ""):gsub("/", "\\")
    if _S.sd ~= "" and _S.sd:sub(-1) ~= "\\" then _S.sd = _S.sd .. "\\" end
    _S.out_dir = _S.sd .. "content\\world-archive"
    _S.bs = tonumber(_ffi.cast("uintptr_t", _ffi.C._wa11_gmh(nil)))
    for _, b in ipairs(_K.b) do
        if _rm(_S.bs + b.g, #b.d) == b.d then _S.bd = b; break end
    end
    _detect_layout()
    _lfn()
    ctx.register("after_set_conditions", _m.after_set_conditions)
    ctx.register("context_reset", _m.context_reset)
    ctx.register("overlay_on", _m.overlay_on)
    ctx.register("key_down", _m.key_down)
    log(string.format("[fl27_world_archive v%s] Loaded: %d comps ready -> %s (dyn=%s)",
        _m.version, #_COMPS, _S.out_dir, tostring(_S.ly and _S.ly.dyn)))
end

return _m
