# Helpdesk Reply Examples

Real replies, shortened. Names, ticket numbers, passport and contract numbers, and client URLs are replaced with `<...>`. Copy the structure and the tone, not the facts.

Common style:

- Start: `Dobrý den,`. End: `S pozdravem` and the name of the user on the next line.
- "We" form: "připravili jsme", "opravíme", "posíláme".
- The client's terms: revizní technik, číselník závad, protokol, zakázka, parameter codes (SYS001), their systems (FaMa, RIS).
- Short paragraphs. Lists only for rules, steps, or the client's numbered points.

## 1. Cause and fix (not deployed yet)

```text
Dobrý den,

revizní technici zadávají tyto závady správně: u bytu vyberou závadu (například „Plynoměr – Únik“) s umístěním „Společné prostory“. Aplikace ale umístění při generování požadavku nezohledňovala a závady zadané u bytu vždy zakládala na byt. Od 20. 3. 2026 se k požadavkům na byt doplňuje kontakt nájemníka z nájemní smlouvy, a proto mu začaly chodit SMS.

Připravili jsme opravu. Závady bytu s umístěním „Společné prostory“ se budou zakládat na dům s kontaktem z revize, stejně jako ostatní závady ve společných prostorách. Nájemníkovi už SMS chodit nebudou a číslo bytu zůstane v popisu požadavku. Revizní technici nemusí na zadávání nic měnit. O nasazení opravy vás budeme informovat.

S pozdravem
<jméno>
```

## 2. Cause and fix that needs an action from the client

```text
Dobrý den,

požadavek s názvem „Plyn_zkoušky těsnosti_PC“ aplikace vytvoří jen tehdy, když revizní technik v číselníku závad vybere samostatnou položku pro zkoušku těsnosti. Tato položka v číselníku zatím není. Technik proto zadává zkoušku těsnosti jako závadu „Stoupací rozvod – Jiná závada“ a požadavek na zkoušku píše jen do komentáře. Aplikace podle komentáře název požadavku neurčuje, a proto vznikl požadavek „Plyn_ostatní závady_PC“.

Na naší straně jsme připravili opravu, aby aplikace tuto položku správně rozpoznala. Do číselníku závad plynu je potřeba doplnit položku „ZÁVADA SP - ZKOUŠKA TĚSNOSTI“ a revizní technici ji budou při zadávání vybírat. Potom se požadavek vygeneruje s názvem „Plyn_zkoušky těsnosti_PC“.

S pozdravem
<jméno>
```

## 3. Deployment to test

```text
Dobrý den,
oprava aktualizace parametru SYS001 je nasazená na testovacím prostředí (HIS verze 1.21.0). Verzi HIS ověříte na adrese <adresa admin panelu>. Stránka je přístupná jen uživatelům s rolí Admin.

Co se změnilo:
Po vyřazení místnosti z bytu systém aktualizuje datum parametru SYS001 na všech zbylých místnostech bytu, které mají Platí do = NULL. Hodnota parametru se nemění.

Nové datum parametru SYS001:
- Pokud je dnes 1. až 27. den v měsíci, datum bude 1. den aktuálního měsíce.
- Pokud je dnes 28. den nebo později, datum bude 1. den následujícího měsíce.

Další chování:
- Pokud místnost nemá parametr SYS001, systém ji přeskočí a v protokolu zobrazí varování.
- Pokud se aktualizace ve FaMa nepodaří, protokol skončí stavem „Uzavřen s chybami“.

Jak ověřit:
1. Zpracujte protokol s vyřazením sklepu nebo jiné místnosti bytu.
2. Ve FaMa zkontrolujte datum parametru SYS001 na zbylých místnostech bytu.

<jméno>
```

## 4. Answer to the client's test

```text
Dobrý den,
děkujeme za test.

1. Datum 7. 12. u parametru SYS001 sklepu v SP je chyba. U nově vzniklého sklepu se datum parametru nenastavilo správně. Opravíme to tak, aby datum bylo stejné jako u ostatních místností, tedy 1. 12.
2. SYS001 u ukončeného sklepu na bytě nezmizel, parametr stále existuje. Sklep má ale platnost ukončenou k 30. 11., a proto se v přehledu Aktuální parametry už nezobrazuje. Jde o standardní chování FaMa.

Oprava už je nasazená na testovacím prostředí.

S pozdravem
<jméno>
```

## 5. Questions before the estimate

```text
Dobrý den, zasílám několik dotazů, které jsou pro nás podstatné pro finální podobu nacenění:

1. ConnectionMethod
V číselníku jsou hodnoty Neurčeno, Přepis, Montáž, Hromadná demontáž, Nedohledán. V jakých případech se má použít Přepis? Pokud elektroměr existuje, má se použít Přepis, a pokud neexistuje, Montáž?

2. Rate
U existujících měřidel předpokládáme, že hodnotu převezmeme z RIS a při zápisu ji vrátíme zpět. Jakou hodnotu máme nastavit u nového měřidla, které v RIS zatím neexistuje?

3. Povinnost atributů
V dokumentaci jsou atributy Rate a BreakerActual povinné. U plynoměrů ale nedávají smysl. Chápeme správně, že povinnost platí jen pro elektroměry?
```

## 6. Implementation proposal with an estimate (shortened)

```text
Dobrý den,
posíláme návrh implementace <co>. Hlavní změna: <jedna věta>. Návrh jsme sepsali v rámci nacenění. Popisuje všechny změny, abychom mohli zkontrolovat, že je řešení úplné.

1. Seznam domů
Dnes <současný stav a jeho problém>.
Nově:
* Aplikace pošle souřadnice oblasti a server vrátí jen domy v této oblasti.
* Počty otevřených požadavků se načtou jedním dotazem pro všechny domy v oblasti.
Beze změny zůstává:
* Domovník vidí jen domy, ke kterým je přiřazen. Master domovník vidí všechny domy.

2. <další oblast>
...

Přínosy
* rychlejší načítání domů a menší objem přenášených dat,
* žádné duplicitní požadavky při pomalé odezvě nebo výpadku spojení.

Odhad pracnosti: 80h
```

For a revised proposal, the first paragraph says what changed: "posíláme upravený návrh implementace. Zapracovali jsme do něj odpovědi a upřesnění z předchozí diskuze. … Hlavní věcná změna je … Odhad pracnosti zůstává 41 h." End with the next step: "Pokud s návrhem souhlasíte, prosíme o přesunutí požadavku do stavu Ke schválení."

## 7. Short status

```text
Dobrý den,
změna byla nasazena na produkční prostředí ve verzi 2.4.09+2.

<jméno>
```
