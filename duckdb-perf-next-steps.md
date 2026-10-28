---
AIGC:
    Label: "1"
    ContentProducer: 001191440300708461136T1XGW3
    ProduceID: aed9bd2c2f3c6f83a54981e0ddb92ca2_41362b1cd1ee11f1a301525400cd780f
    ReservedCode1: eMrVMfbX7E9089goMdUPx+3M4jE+58f3fsNz1MdD13Le7y4Sn5cFu5xlvTiCwZE1VqofbTiEWOUnbmoaN0lQv5vQhe3Sxkfi7bUDuLt6Jr9TempYj+B2DLX/Gs7caEO6OkDb9GWkzpWtp2SXAGtm8jzzHXW7ZwwF//QH0Rb6ZQ3SRs9a6ngTt2ISKwI=
    ContentPropagator: 001191440300708461136T1XGW3
    PropagateID: aed9bd2c2f3c6f83a54981e0ddb92ca2_41362b1cd1ee11f1a301525400cd780f
    ReservedCode2: eMrVMfbX7E9089goMdUPx+3M4jE+58f3fsNz1MdD13Le7y4Sn5cFu5xlvTiCwZE1VqofbTiEWOUnbmoaN0lQv5vQhe3Sxkfi7bUDuLt6Jr9TempYj+B2DLX/Gs7caEO6OkDb9GWkzpWtp2SXAGtm8jzzHXW7ZwwF//QH0Rb6ZQ3SRs9a6ngTt2ISKwI=
---

# DB::DuckDB 鎬ц兘鍐嶄紭鍖栬瘎浼帮細鐡堕瀹氫綅涓?API 褰㈡€侀€夋嫨

鐜锛歐indows 11 / Rakudo Star 2026.09 / DuckDB **v2.0.0-dev1**锛圓lien::Libduckdb 鑷紪璇戯級
鏂规硶锛氱粫寮€ DB::DuckDB 鐩存帴鐢?NativeCall 缁戝畾鐨?C API 寤哄熀绾匡紝涓庣幇鏈?Raku 灞?API 鍚屾暟鎹泦瀵圭収锛堝唴瀛樺簱锛夈€?鎵€鏈夋暟瀛椾负鏈満瀹炴祴锛岄潪浼扮畻銆?
---

## 涓€銆佺粨璁烘憳瑕?
1. **Raku 渚ц惤鍦帮紙瑙ｇ爜 + 瑁呯锛夊崰鏁翠釜璇诲彇鑰楁椂鐨?99% 浠ヤ笂**锛孌uckDB 寮曟搸鏈韩涓嶆槸鐡堕銆?   1M 琛?脳 4 鍒楀叏鎵細C 灞?29鈥?1 ms锛岀幇鏈?`column-arrays` **15 104 ms**锛堚増390脳锛夈€?2. 鐜版湁瑙ｇ爜蹇矾寰勬湁涓€涓?*缁撴瀯鎬х己闄?*锛氬彧瑕佽鍒?chunk 甯?validity bitmap锛堝惈 NULL锛夛紝鏁村垪閫€鍥為€愬€?decoder銆?   BIGINT 1M 琛岋細鏃?NULL 745 ms 鈫?10% NULL **4 286 ms**锛?.7脳锛夈€傝繖鏄崟鐐规敹鐩婃渶澶х殑淇椤广€?3. **鍐欏叆鏄綋鍓嶄笌 SQLite 宸窛鐨勪富瑕佹潵婧愶紝涓旀湁涓€鏉?19脳 鐨勭幇鎴愯В娉?*锛?   10 涓囪 脳 4 鍒楋紝Appender 330 ms vs 澶氬€?INSERT锛堜簨鍔″唴锛? 453 ms銆?4. **鑴辩 `DB` role 鑷啓 API锛屽鎬ц兘鐨勭洿鎺ユ敹鐩婂緢灏?*锛堢偣鏌ュ満鏅害 15鈥?0%锛屽叾浣?<5%锛夛紱
   role 鍙槸钖勫３锛岀湡姝ｅ喅瀹氭€ц兘鐨勬槸 API 褰㈡€侊紙鍒楀紡/娴佸紡/闆舵嫹璐濓級锛岃€岃繖浜涘湪淇濈暀 role 鐨勫墠鎻愪笅涔熻兘鍔犮€?   鈫?寤鸿"鍙岃建"鑰岄潪"寮冪敤 role"銆?
---

## 浜屻€佸疄娴嬫暟鎹?
### 2.1 鍗曞垪 100 涓囪钀藉湴鎴愭湰锛堢幇鏈?`column($i)`锛?
| 鍒楃被鍨?| 鏃?NULL | 10% NULL | 姣忓€兼垚鏈紙鏃?NULL锛?|
|---|---:|---:|---:|
| BIGINT | 745 ms | 4 286 ms | 0.75 碌s |
| INTEGER | 887 ms | 鈥?| 0.89 碌s |
| SMALLINT | 1 754 ms | 鈥?| 1.75 碌s |
| DOUBLE | 2 252 ms | 6 070 ms | 2.25 碌s |
| VARCHAR | 5 169 ms | 6 328 ms | 5.17 碌s |
| DECIMAL(21,1) | 6 783 ms | 鈥?| 6.78 碌s |

瀵圭収锛氬悓涓€浠芥暟鎹湪 C 灞傦紙`duckdb_fetch_chunk` + `duckdb_vector_get_data` 閬嶅巻锛?9鈥?1 ms銆?
### 2.2 璇彞绾у浐瀹氬紑閿€锛?00 娆′富閿偣鏌ワ級

| 璺緞 | 鎬昏€楁椂 | 鍗曟 |
|---|---:|---:|
| `SELECT 1` 脳 500锛堜粎 execute + destroy锛?| 44 ms | 0.090 ms |
| prepared 澶嶇敤 + bind + execute + destroy锛堢函 C锛?| 193 ms | 0.387 ms |
| 瀛楅潰閲?SQL + destroy锛堢函 C锛?| 206 ms | 0.413 ms |
| 鐜版湁 Raku 灞?prepared 澶嶇敤锛堝惈 Result + 瑙ｇ爜锛?| 243 ms | 0.486 ms |

涓や釜瑕佺偣锛?- **prepared 澶嶇敤鐩稿瀛楅潰閲忓彧蹇?5%**锛屽浐瀹氭垚鏈湪 `execute`锛圖uckDB 姣忔寤虹粨鏋?浜嬪姟锛夛紝涓嶅湪 `prepare`銆?- Raku 灞傜浉瀵圭函 C 澶氬嚭 **0.07鈥?.10 ms/璇彞**锛岃繖灏辨槸 `DB` role + Result 瀵硅薄 + 瑙ｇ爜鐨勫叏閮ㄥ紑閿€銆?
### 2.3 鍐欏叆锛欰ppender vs 澶氬€?INSERT锛?0 涓囪 脳 4 鍒楋級

| 璺緞 | 鑰楁椂 |
|---|---:|
| Appender锛坄duckdb_append_*` + `end_row`锛孯aku 寰幆 40 涓囨璋冪敤锛?| **330 ms** |
| 澶氬€?INSERT锛? 000 琛?鍙ワ紝鍖呭湪浜嬪姟閲?| 6 453 ms |

**19.5脳**銆傛敞鎰?Appender 杩?330 ms 閲岃繕鏈夊ぇ閲?Raku鈫扖 璋冪敤寮€閿€锛岃嫢鏀圭敤 `duckdb_append_data_chunk` 鏁村潡鎻愪氦杩樿兘鍐嶉檷銆?
### 2.4 鐗╁寲 vs 娴佸紡锛?M 脳 4 鍒楀叏鎵級

| 璺緞 | 棣栧潡鍙敤 | 鎬昏€楁椂 |
|---|---:|---:|
| `duckdb_execute_prepared`锛堝叏鐗╁寲锛?| 28 ms | 37鈥?1 ms |
| `duckdb_execute_prepared_streaming` + `stream_fetch_chunk` | **7.4 ms** | 29.5 ms |

娴佸紡鎬绘椂闂村彧蹇?1.1鈥?.3脳锛屼絾**棣栧潡寤惰繜浣?3.8脳**锛屼笖宄板€煎唴瀛樹笉闅忕粨鏋滈泦绾挎€у闀库€斺€斿"杈硅杈瑰鐞?澶х粨鏋滈泦"鏄粨鏋勬€т紭鍔裤€?
### 2.5 浼氳瘽鍙傛暟褰卞搷锛?M 琛屾壂鎻忥級

| 閰嶇疆 | 鑰楁椂 |
|---|---:|
| 榛樿 | 37.0 ms |
| `SET preserve_insertion_order=false` + `SET threads=8` | **15.8 ms**锛?.34脳锛?|

### 2.6 鍏跺畠

- 100 涓囪 4 鍒?`column-arrays`锛?5 104 ms锛沗hashes` 10 涓囪 脳 4 鍒楋細1 939 ms銆?- 鑱氬悎涓嶄笅浼?Raku锛坄SELECT count(*), sum(v), max(d)`锛夛細5.3 ms 鈥斺€?寮曟搸渚у嚑涔庡厤璐癸紝鑳芥帹鍒?SQL 渚х殑宸ヤ綔閮藉簲鎺ㄣ€?
---

## 涓夈€佺摱棰堝綊鍥?
| 灞?| 鐜拌薄 | 褰掑洜 |
|---|---|---|
| DuckDB 寮曟搸 | 1M脳4 鍒?29鈥?1 ms | 宸叉帴杩戞瀬闄愶紝鏃犱紭鍖栫┖闂?|
| 璇彞鍥哄畾鎴愭湰 | 0.09 ms/璇彞锛坄SELECT 1`锛?| DuckDB 2.0 姣忔 execute 寤虹粨鏋滃璞★紝缁戝畾灞傛棤娉曠粫杩?|
| C API 杈圭晫 | `fetch_chunk` 鍏ㄨ蛋瀹屽彧鍔?8鈥?2 ms | 涓嶆槸鐡堕 |
| **Raku 钀藉湴** | **鍗?99%** | 姣忓€间竴涓?Int/Num/Str 瑁呯 + Array push |
| **NULL 閫€鍖?* | 5.7脳 鍙樻參 | `decode-into` 閲?`return False if $validity.defined` 鏁村垪閫€鍥為€愬€?decoder |
| DECIMAL | 6.78 碌s/鍊?| 璧版枃鏈覆鏌?bignum 璺緞锛屾湭鐢?scale 鍋氬畾鐐规崲绠?|
| 鍐欏叆 | 6.45 s / 10 涓囪 | 璧?SQL 鏂囨湰澶氬€?INSERT锛岃瑙ｆ瀽鍣ㄩ€愬€艰В鏋?|

---

## 鍥涖€佷紭鍖栨竻鍗曪紙鎸?ROI 鎺掑簭锛?
### P0 绔嬪嵆鍋氾紙鏀瑰姩灞€閮紝鏀剁泭 5鈥?0脳锛?
**1. validity 浣嶅浘鍐呰仈澶勭悊锛岀姝㈡暣鍒楅€€鍖?*
鐜扮姸锛歚Result::!decode-into` 寮€澶?`return False if $validity.defined`銆?鏀规硶锛氫笉鏁村垪閫€鍖栵紝鍦ㄦ壒閲忓惊鐜噷鎸?64 浣嶅瓧鍋氫綅娴嬭瘯锛?
```raku
my CArray[uint64] $m = nativecast(CArray[uint64], $validity);
loop (; $r < $size; $r++) {
    @dst.push: ($m[$r +> 6] +& (1 +< ($r +& 63)))
        ?? $a[$r].Int !! Any;   # Any = NULL 鍗犱綅
}
```
棰勬湡锛欱IGINT 甯?NULL 4 286 鈫?~800 ms銆傝嫢瑕佹洿蹇紝娌跨敤 `VarcharShim` 鐨勬€濊矾鍐欎竴涓?C shim锛?涓€娆￠亶鍘嗘妸鏈夋晥鍊?compact 鎴愯繛缁暟缁?+ 杈撳嚭 null 绱㈠紩琛紝Raku 渚у彧鍋氭棤鍒嗘敮 push銆?
**2. DECIMAL 瀹氱偣蹇矾寰?*
`duckdb-decimal-width/scale/internal-type` 宸叉湁缁戝畾銆俿cale 鈮?9 涓?internal 涓?int64 鏃剁洿鎺ョ敤
`$a[$r] / 10**$scale`锛坄10**$scale` 鎻愬埌寰幆澶栵級锛屼笉蹇呰蛋鏂囨湰娓叉煋銆?棰勬湡锛?.78 鈫?1 碌s 绾э紙6脳锛夈€?
**3. 鍐欏叆璧?Appender**
`Connection.execute`/鎵归噺 `insert` 妫€娴?鍚屼竴琛ㄨ繛缁?INSERT"鏃讹紝鍒?`duckdb_appender_create` +
`append_*` + `end_row`锛屼簨鍔″寘涓€灞傘€傝嫢鑳芥暣鎵规瀯閫?`duckdb_data_chunk` 鍚?`duckdb_append_data_chunk`锛?姣旈€愬€?append 鏇村揩銆?棰勬湡锛?.45 s 鈫?0.3 s 閲忕骇锛?9脳锛夛紝鐩存帴鎶瑰钩涓?SQLite 鐨勫啓鍏ュ樊璺濄€?
**4. 浼氳瘽榛樿鍙傛暟鍙厤**
`preserve_insertion_order=false`銆乣threads`銆乣memory_limit` 閫氳繃鏋勯€犲弬鏁?灞炴€т笅鍙戯紙榛樿淇濆畧锛岃瀵嗛泦鍦烘櫙寤鸿寮€锛夈€?棰勬湡锛氭壂鎻?2.3脳銆?
### P1 缁撴瀯鎬ф敼閫狅紙鏀剁泭鏈€澶э紝闇€瑕佹柊 API 闈級

**5. 闆惰绠卞垪瑙嗗浘 `column-view($i)`**
杩斿洖瀵硅薄鍐呴儴鎸佹湁 `Buf`锛堟妸 vector data `memcpy` 鍒?Raku 绠＄悊鐨勭紦鍐插尯锛?M脳8B 鈮?8 MB銆佺害 2 ms锛夋垨瀵圭粨鏋滀繚娲荤殑瑁告寚閽堣鍥撅紝
鏆撮湶 `.int64($i)` / `.num64($i)` / `.sum` / `.slice`銆傜敤鎴烽亶鍘嗘椂涓嶅仛浠讳綍瀵硅薄鍒嗛厤銆?棰勬湡锛?M BIGINT 745 ms 鈫?30 ms 閲忕骇锛?0脳+锛夈€?娉ㄦ剰锛歚duckdb_data_chunk_copy` 鍦?2.0 **鏈鍑?*锛宑hunk 鐢熷懡鍛ㄦ湡鍙兘闈?result 淇濇椿鎴栬嚜琛?memcpy銆?
**6. 娴佸紡 chunk 杩唬**
`for $res.chunks -> $chunk { ... }`锛屽熀浜?`duckdb_execute_prepared_streaming` + `duckdb_stream_fetch_chunk`锛?.0 鍧囧凡瀵煎嚭锛屽疄娴嬪彲鐢級銆?鏀剁泭锛氶鍧?7.4 ms銆佸嘲鍊煎唴瀛樻亽瀹氥€?
**7. Arrow 鐩撮€氾紙鍙€夛紝鐢熸€佷环鍊硷級**
2.0 瀵煎嚭 `duckdb_v2_arrow_exporter_create/get_schema/next_array`銆乣duckdb_result_arrow_array`銆?`duckdb_v2_arrow_result_to_arrow_c_stream`銆傚彲璺宠繃鑷爺瑙ｇ爜锛岀洿鎺ヨ Arrow buffer锛屼篃鑳介浂鎷疯礉鍠傜粰鍏跺畠缁勪欢銆?
### P2 鍙€?
- 鍒嗗潡骞惰瑙ｇ爜锛堟瘡绾跨▼鐙珛 chunk锛涙敞鎰?result 涓?chunk 鐨勭嚎绋嬪畨鍏ㄤ笌閲婃斁椤哄簭锛夈€?- `SELECT 1` 绾у埆鐨?0.09 ms 鍥哄畾鎴愭湰灞?DuckDB 鍐呴儴锛岀粦瀹氬眰鏃犺В锛涚偣鏌ュ瘑闆嗗満鏅敤 IN 鍒楄〃鎵归噺鍖栨洿鏈夋晥銆?
---

## 浜斻€?涓嶇敤 DB role銆佽嚜宸卞仛 API"鐨勮瘎浼?
### 5.1 role 鐨勭湡瀹炴垚鏈?
| 鍦烘櫙 | Raku 灞傞檮鍔犲紑閿€ | 鍗犳瘮 |
|---|---:|---:|
| 鐐规煡锛堝崟琛岀粨鏋滐級 | 0.07鈥?.10 ms/璇彞 | 15鈥?0% |
| 澶х粨鏋滈泦璇诲彇 | 15 104 ms 涓?role 鍗忚閮ㄥ垎 < 1% | 鈮? |
| 鍐欏叆 | 涓?role 鏃犲叧 | 0 |

`DB` role 鏄杽澹筹細`DB::Result` 鎻愪緵 `.row/.array/.hash/.hashes/.arrays`锛宍DB::Connection` 鎻愪緵 `.query/.execute/.prepare`銆?瀹冨甫鏉ョ殑鎴愭湰涓昏鏄?蹇呴』鏋勯€犱竴涓?Result 瀵硅薄 + 鏀寔閫愯鍗忚"锛岃€屼笉鏄瘡琛屾瘡鍒楃殑棰濆浠ｇ悊銆?
### 5.2 缁撹

- **涓烘€ц兘鏀惧純 role锛屾敹鐩婁笂闄愮害 15%锛堢偣鏌ワ級锛屽钩鍧?<5%锛屼笉鍊笺€?*
  鐪熸鐨?20鈥?00脳 鏀剁泭鏉ヨ嚜"瑕佷笉瑕佹妸鏁版嵁钀藉湴鎴?Raku 瀵硅薄"锛屼笌 role 鏃犲叧銆?- 鐜版湁 `DB::SQLite` 鍏煎灞傘€佺敤鎴峰凡鏈変唬鐮併€佷互鍙?`DB` 鐢熸€侊紙`DB::Result` 鐨?hashes/arrays 濂戠害锛夐兘搴斾繚鐣欍€?- **寤鸿鍙岃建**锛?  - `DB::DuckDB`锛坄does DB`锛変繚鎸佺幇鐘?+ P0 淇锛孌B 鎺ュ彛浣跨敤鑰呮棤鎰熺煡鍦板彉蹇紱
  - 鏂板鍘熺敓蹇矾寰勫懡鍚嶇┖闂达紙濡?`DB::DuckDB::Raw` / `DB::DuckDB::Chunks`锛夛紝鎻愪緵
    `column-view`銆乣chunks`銆乣appender`銆乣arrow`锛屼緵杩芥眰鏋侀檺鍚炲悙鐨勪唬鐮佷娇鐢紱
  - 鍦?Result 涓婄洿鎺ユ寕 `.chunks` / `.column-view` 绛変环鏂规硶涔熷彲浠ワ紝绛変环浜庢妸蹇矾寰勫仛鎴?role 鐨勮秴闆嗐€?
### 5.3 鑻ュ潥鎸佸畬鍏ㄩ噸鍐欙紙涓?`does DB`锛?
鍙锛屽伐浣滈噺 鈮?閲嶅啓 `Result`锛?97 琛岋級+ `Connection`锛?51 琛岋級+ `Statement`锛?18 琛岋級锛屼富瑕侀闄╀笉鏄€ц兘鑰屾槸锛?
- chunk/result 鐢熷懡鍛ㄦ湡涓庨噴鏀鹃『搴忥紙`duckdb_data_chunk_copy` 涓嶅彲鐢紝2.0 ABI 鏃?copy 璇箟锛夛紱
- 涓?DBIish/DB 鐢熸€佽劚閽╁悗鐨勮縼绉绘垚鏈紱
- 鐜版湁 `DB::SQLite` 瀵规瘮鍩哄噯涓庣敤鎴疯剼鏈渶瑕佹敼鍐欍€?
闄ら潪鐩爣鏄仛鎴?Raku 鐨?Arrow/chunk 绾ф暟鎹簱瀹㈡埛绔?鑰岄潪"DuckDB 鐨?DB 椹卞姩"锛屽惁鍒欎笉寤鸿銆?
---

## 鍏€佸缓璁墽琛岄『搴?
1. P0-1锛圢ULL 浣嶅浘锛夆啋 2. P0-3锛圓ppender 鍐欏叆锛夆啋 3. P0-2锛圖ECIMAL锛夆啋 4. P0-4锛堜細璇濆弬鏁帮級
5. P1-5锛坄column-view` 闆惰绠憋級鈫?6. P1-6锛堟祦寮?chunks锛夆啋 7. P1-7锛圓rrow锛屾寜闇€锛?
P0 鍏ㄩ儴涓哄眬閮ㄦ敼鍔紝棰勮鑳芥妸"璇诲彇 1M 琛?4 鍒?浠?15 s 鍘嬪埌 2 s 鍐呫€佸啓鍏?10 涓囪浠?6.4 s 鍘嬪埌 0.3 s锛?P1-5 钀藉湴鍚庢墠鑳借繘鍏?100 ms 閲忕骇锛堝彈 Raku 瀵硅薄妯″瀷闄愬埗锛岀函 Raku 灞傛棤娉曞啀寰€涓嬶級銆?
---

## 闄勶細鏈満澶嶆牳鍛戒护

```
# 鍐欏叆璺緞鍩哄噯锛堝崟杩涚▼鍗曟ā寮忥紝閬垮厤 GC 鍣０浜ゅ弶姹℃煋锛?raku -Ilib tools/perf/bench-write.raku <sql|prepared|insert-rows|exec-many|appender> 100000 1000

# P0-3 / P0-4 鍥炲綊锛堝啓鍏ヨ矾寰?+ 浼氳瘽鍙傛暟锛?raku -Ilib tools/perf/regress-p03-p04.raku
```

> 鏃╂湡涓€娆℃€ф帰閽堬紙`probe3/6/7` 绛夛級宸查殢璋冭瘯娈嬬暀娓呯悊锛屽熀绾挎暟鎹涓婃枃琛ㄦ牸銆?*锛堝唴瀹圭敱AI鐢熸垚锛屼粎渚涘弬鑰冿級*

