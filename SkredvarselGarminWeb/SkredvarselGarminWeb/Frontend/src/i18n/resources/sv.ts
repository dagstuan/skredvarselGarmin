export const faqSv = {
  title: "Vanliga frågor",
  problemsHelpAlt: "Förklaring av lavinproblem",
  items: {
    installApp: {
      question: "Hur installerar jag appen?",
      answer: `
        <ol>
          <li>Gå till <ciq>Connect IQ Store</ciq> och ladda ner appen till din klocka. Du kan också behöva installera appen "Connect IQ Store" på din mobiltelefon.</li>
          <li><subscribe>Köp ett abonnemang på appen</subscribe>.</li>
          <li>Starta appen på klockan. Då ska en kod visas som du behöver skriva in.</li>
          <li>Gå till <account>Konto</account> och skriv in koden som visas på klockan.</li>
          <li>Tack så mycket! 🎉</li>
        </ol>`,
    },
    detailSymbols: {
      question: "Vad betyder symbolerna i detaljvyn?",
      answer: `
        <problemsHelp>
          <p>Rött markerar det område som är mest utsatt.</p>
          <ol>
            <li>Väderstreck som är mest utsatta för lavinproblemet.</li>
            <li>Var i fjället lavinproblemet finns.</li>
            <li>Höjder över havet där lavinproblemet förekommer.</li>
            <li>Prognostiserad faranivå för lavinproblemet.</li>
          </ol>
          <p>Obs! Det finns alltid lokala variationer, och de röda områdena visar de mest utsatta platserna. Det betyder att lavinproblemet också kan finnas i andra områden, men det förväntas vara mindre utbrett där.</p>
        </problemsHelp>`,
    },
    paymentMethods: {
      question: "Kan jag betala med något annat än Vipps?",
      answer:
        'Ja! Du kan betala med kort via Stripe, som även stöder Apple Pay och Google Pay, eller med Vipps. Garmin erbjuder inte betalning för appar i sin egen "Connect IQ Store", så betalningen sker här på skredvarsel.app.',
    },
    compatibleWatches: {
      question: "Vilka klockor fungerar appen på?",
      answer: `
        <p>Appen fungerar på de flesta nyare Garmin-klockor med färgskärm. En fullständig översikt finns i <ciq>Connect IQ Store</ciq>. Om din klocka har stöd för musik är sannolikheten större att appen fungerar, eftersom de klockorna har mer minne.</p>
        <p>Klockor där appen inte fungerar på grund av begränsat minne:</p>
        <unsupportedWatches/>`,
    },
    whyNotMyWatch: {
      question: "Varför fungerar den inte på min klocka?",
      answer:
        "Jag har försökt få appen att fungera på så många klockor som möjligt, och nya klockor läggs till efter hand. Om appen inte fungerar på din klocka beror det troligen på minnesbegränsningar i själva klockan. Garmin-klockor har mycket strikta krav på minnesanvändning för att bevara batteritiden.",
    },
    weirdLayout: {
      question: "Det ser konstigt ut på min skärm.",
      answer:
        "Vissa Garmin-klockor med mycket liten skärm har begränsat utrymme för att visa information. Jag arbetar fortfarande med att få appen att fungera perfekt på små skärmar. Jag har heller inte testat alla fysiska klockor, eftersom jag inte äger allihop. Skicka gärna en bild på hur det ser ut på din klocka så att jag kan förbättra layouten.",
    },
    sources: {
      question: "Var kommer varningarna ifrån?",
      answer:
        "Norska varningar hämtas från den norska lavinvarningstjänsten och <varsom>www.varsom.no</varsom> via deras öppna API som finns <varsomApi>här</varsomApi>. Svenska lavinprognoser hämtas från Naturvårdsverket och <lavinprognoser>www.lavinprognoser.se</lavinprognoser>.",
    },
    updateFrequency: {
      question: "Hur ofta uppdateras varningarna?",
      answer:
        "Klockan hämtar varningarna en gång i timmen och lagrar dem på klockan. De hämtas också på nytt när du öppnar appen om de är gamla. Om varningarna är äldre än 24 timmar visas de inte längre.",
    },
    internetConnection: {
      question: "Hur kommunicerar klockan med internet?",
      answer:
        "Klockan är beroende av Bluetooth-anslutning till din mobiltelefon för att hämta varningar från internet, eftersom nästan inga Garmin-klockor har direkt internetåtkomst. Om din klocka har gamla varningar eller slutar visa dem kan det bero på att klockan har tappat kontakten med mobilen.",
    },
    beaconInterference: {
      question: "Kan klockan störa en lavinsändare?",
      answer: `
        <p>Precis som en mobiltelefon kan störa en lavinsändare finns det också en viss möjlighet att en smartklocka kan orsaka störningar. Därför rekommenderas det att stänga av kommunikationen med mobiltelefonen under turen. En <research>forskningsartikel</research> från 2014 rekommenderade att bära klockan på den hand du inte använder för lavinsändaren i sökläge.</p>
        <p>För att stänga av kommunikationen med mobilen under turen kan du på de flesta Garmin-klockor konfigurera ett energiläge ("Power mode") under en aktivitet. Du kan välja ett energiläge för din topptursaktivitet som stänger av mobilkommunikationen. Läs klockans manual för att se hur du gör detta på just din modell.</p>`,
    },
    whyPaid: {
      question: "Varför är inte appen gratis?",
      answer:
        "För att få appen att fungera med Garmin behöver jag driva en liten webbtjänst som behandlar varningarna från Varsom och Lavinprognoser och tar bort onödig information för visning på klockan. Appen kostar lite för att jag ska kunna hålla den tjänsten igång utan att förlora pengar.",
    },
    sourceCode: {
      question: "Kan jag se appens källkod?",
      answer:
        "Ja. Hela appen, inklusive den här webbplatsen, finns öppet tillgänglig på <sourceCode>GitHub</sourceCode>.",
    },
    vippsLogin: {
      question: "Varför kan jag inte längre logga in med Vipps?",
      answer:
        'Vipps har ändrat sina villkor, och "Logga in med Vipps" är nu en <vippsPrices>betaltjänst</vippsPrices>. Jag tycker att priset Vipps har valt är orimligt högt, och därför har jag ersatt Vipps-inloggning med e-postinloggning. Om du har problem med att logga in får du gärna höra av dig.',
    },
    bugReport: {
      question: "Jag hittade ett fel!",
      answer: "Hör av dig så ska jag försöka fixa det.",
    },
    contact: {
      question: "Jag undrar fortfarande över något. Hur kan jag kontakta dig?",
      answer:
        "Kontakta mig på <instagram>Instagram</instagram> eller via <email>e-post</email> om du fortfarande undrar över något.",
    },
  },
} as const;

export const privacySv = {
  title: "Integritetspolicy",
  intro:
    "När du använder skredvarsel.app ger du oss tillgång till information om dig. Här kan du läsa vilka uppgifter vi samlar in, hur vi gör det och vad vi använder dem till.",
  about: {
    title: "Om skredvarsel.app",
    paragraph1:
      "Skredvarsel.app ägs av Dag Stuan och säljer abonnemang på en app som visar lavinvarningar på Garmin-klockor. I enlighet med norsk personuppgiftslagstiftning och EU:s allmänna dataskyddsförordning är skredvarsel.app personuppgiftsansvarig för de personuppgifter som behandlas av företaget.",
    contactIntro: "Vi har följande kontaktuppgifter:",
    addressLabel: "Adress",
    addressValue: "Marie Wexelsens veg 6, 7045 Trondheim",
    orgNumberLabel: "Organisationsnummer",
    orgNumberValue: "926 049 690",
  },
  personalData: {
    title: "Vad är personuppgifter?",
    paragraph:
      "Personuppgifter är information som kan kopplas till en person, till exempel namn, bostadsort, telefonnummer, e-postadress eller IP-adress. Information om hur du använder vår tjänst, till exempel vilka produkter du har tittat på eller köpt, räknas också som personuppgifter.",
  },
  collectedInfo: {
    title: "Vilka uppgifter samlar vi in?",
    paragraph:
      "När du loggar in får vi ditt namn och din e-postadress från den inloggningsmetod du väljer: e-post, Google eller Facebook. Om du köper ett abonnemang utan att vara inloggad får vi samma uppgifter från Vipps eller Stripe. Vi lagrar namn och e-postadress så att du senare kan logga in, se status för ditt abonnemang och säga upp det vid behov.",
  },
  statistics: {
    title: "Besöksstatistik",
    paragraph1:
      "Vi använder statistikverktyget Umami, som vi driver själva på stats.skredvarsel.app, för att se hur många som besöker webbplatsen och vilka sidor som används. Vi registrerar vilka sidor du besöker och när, vilken sida du kom från, webbläsare, operativsystem, enhetstyp, skärmstorlek, språk och ungefärlig plats (land, region och stad).",
    paragraph2:
      "Umami använder inte kakor. Din IP-adress används för att hitta ungefärlig plats och för att skapa en kod som skiljer besök från varandra, men den lagras inte i statistiken. Statistiken kopplas inte till ditt användarkonto, och vi delar den inte med andra eller använder den för marknadsföring.",
  },
  cookies: {
    title: "Kakor",
    paragraph1:
      "Kakor används på skredvarsel.app. En kaka är en liten textfil som skickas till webbläsaren och placeras på din dator, surfplatta eller mobil när du besöker en webbplats. Den kan användas för att komma ihåg information om dina besök och till exempel spåra dina inställningar, såsom språkval.",
    paragraph2:
      "Vi använder kakor för att förbättra och förenkla ditt besök. Vi använder inte kakor för att lagra personlig information om du inte har gett oss tillstånd till det. Vi använder heller inte kakor för att lämna ut personuppgifter till tredje part.",
    paragraph3:
      "De flesta webbläsare accepterar automatiskt kakor. Samtycke till användning av kakor anses vara givet om din webbläsare är inställd på att acceptera dem. Detta gäller även om godkännandet är förinställt i webbläsaren. Du kan dock ta bort och kontrollera kakor via din webbläsare. Du kan till exempel ta bort alla kakor eller välja att få en avisering varje gång en ny kaka skickas till din enhet. Observera att om du begränsar kakor kan det påverka webbplatsens funktionalitet. Många interaktiva funktioner på webbplatsen är beroende av kakor.",
    theme:
      "Om du väljer ljust eller mörkt färgtema längst ned på sidan kommer din webbläsare ihåg det (theme) tills du väljer System igen. Det skickas inte till oss.",
  },
  cookieTypes: {
    title: "Vilka kakor används?",
    intro: "Skredvarsel.app använder följande kakor:",
    paymentTitle: "Betalning",
    vippsProvider: "Vipps återkommande betalningar",
    vippsPolicyPrefix:
      "Vipps samlar in information enligt sina egna riktlinjer, som du kan läsa i ",
    vippsPolicyLabel: "Vipps integritetspolicy",
    stripeProvider: "Stripe (kortbetalning)",
    stripePolicyPrefix:
      "Stripe samlar in information enligt sina egna riktlinjer, som du kan läsa i ",
    stripePolicyLabel: "Stripes integritetspolicy",
  },
  deletionRequest: {
    title: "Begäran om radering av data",
    paragraphBefore:
      "I enlighet med dataskyddslagstiftningen kan du be oss att radera dina personuppgifter. Detta kan göras genom att kontakta ",
    paragraphAfter: ".",
  },
} as const;

export const salesConditionsSv = {
  title: "Köpvillkor",
  intro:
    "Dessa köpvillkor gäller för försäljning av varor och tjänster till konsumenter av Skredvarsel for Garmin. Med konsument avses en fysisk person som inte huvudsakligen handlar som ett led i näringsverksamhet.",
  seller: {
    title: "Säljare",
    paragraph:
      "Dag Stuan\nOrganisationsnummer: 926 049 690\nAdress: Marie Wexelsens veg 6, 7045 Trondheim\nNedan även kallad ”vi”, ”oss” eller ”skredvarsel.app”.",
  },
  buyer: {
    title: "Köpare",
    paragraph:
      "Köparen är den person som anges som köpare i beställningen, nedan även kallad ”du” eller ”din”.",
  },
  payment: {
    title: "Betalning",
    paragraph:
      "Du kan betala med Vipps eller med kort via Stripe. Abonnemanget betalas årsvis, och betalningen debiteras automatiskt i början av varje årsperiod. Betalningen förnyas automatiskt tills ditt abonnemang avslutas. Du kan avsluta ditt abonnemang när som helst enligt beskrivningen nedan.",
  },
  fees: {
    title: "Avgifter",
    paragraph:
      "För att få tillgång till applikationen på klockan måste du betala en abonnemangsavgift. Abonnemangsavgiften betalas årsvis och i förskott. Du godkänner att betala abonnemangsavgiften kopplad till ditt konto på skredvarsel.app. Skredvarsel.app förbehåller sig rätten att höja abonnemangsavgifterna, eventuella relaterade skatter eller att införa nya avgifter när som helst med skäligt varsel.",
  },
  renewal: {
    title: "Automatisk förnyelse av abonnemang",
    paragraph:
      "Abonnemangsavgiften debiteras automatiskt i början av varje årsperiod och förnyas automatiskt tills ditt abonnemang avslutas. Din abonnemangsavgift kommer att vara densamma som den ursprungliga avgiften om du inte får besked om något annat i förväg. Du kan avsluta ditt abonnemang när som helst enligt beskrivningen nedan.",
  },
  delivery: {
    title: "Leverans",
    paragraph:
      "Efter godkänd betalning får du tillgång till data på din klocka.",
  },
  cancellation: {
    title: "Uppsägning av abonnemang",
    paragraph:
      "Du kan avsluta ditt abonnemang på sidan ”Konto”. Om du har betalat med Vipps väljer du ”Avsluta abonnemang”. Om du har betalat med kort väljer du ”Gå till Stripe för att hantera abonnemanget” och avslutar abonnemanget där. Uppsägningen träder i kraft vid slutet av den aktuella faktureringsperioden. Du kan förnya abonnemanget när som helst utan att öppna ett nytt konto, även om abonnemangsavgifterna kan ha höjts. Du kan radera ditt konto när som helst.",
  },
  withdrawal: {
    title: "Ångerrätt",
    paragraph:
      "Alla abonnemang har 14 dagars ångerrätt. Observera att ångerrätten endast gäller nya köp och inte automatisk förnyelse av ditt abonnemang. För att ångra ditt köp, skicka ett e-postmeddelande till d.stuan@gmail.com. Du får gärna skriva varför du vill ångra köpet, eftersom detta hjälper oss att förbättra tjänsten i framtiden. Om du använder din ångerrätt får du tillbaka värdet av tjänsten vid köptillfället. Beloppet återbetalas till det betalningssätt som användes vid köpet.",
  },
  disputeResolution: {
    title: "Tvistlösning",
    paragraph:
      "Klagomål ska riktas till säljaren inom skälig tid. Parterna ska försöka lösa eventuella tvister i godo. Om detta inte lyckas kan köparen kontakta Forbrukerrådet (Norges konsumentråd) för medling. Forbrukerrådet nås på telefon 23 400 500 eller via www.forbrukerradet.no.",
  },
  defects: {
    title: "Fel i varan - köparens rättigheter och reklamationsfrist",
    paragraph:
      "Om det finns ett fel i varan måste köparen inom skälig tid efter att felet upptäckts eller borde ha upptäckts meddela säljaren att felet åberopas. En reklamation anses alltid ha skett i tid om den görs inom två månader från att felet upptäcktes eller borde ha upptäckts. Reklamation kan göras senast två år efter att köparen tog emot varan. För att reklamera ditt köp, skicka ett e-postmeddelande till d.stuan@gmail.com med en beskrivning av felet i varan.",
  },
} as const;

export const seoSv = {
  home: {
    title: "Skredvarsel for Garmin",
    description:
      "Lavinvarningar från Varsom och Lavinprognoser direkt på din Garmin-klocka.",
  },
  account: {
    title: "Konto | Skredvarsel for Garmin",
    description:
      "Hantera ditt abonnemang, dina klockor och din personliga information.",
  },
  subscribe: {
    title: "Köp abonnemang | Skredvarsel for Garmin",
    description:
      "Köp ett abonnemang med Vipps eller Stripe för att få lavinvarningar på din Garmin-klocka.",
  },
  addWatch: {
    title: "Lägg till klocka | Skredvarsel for Garmin",
    description:
      "Koppla din Garmin-klocka till abonnemanget och lägg till den på ditt konto.",
  },
  login: {
    title: "Logga in | Skredvarsel for Garmin",
    description:
      "Logga in för att hantera ditt abonnemang och dina Garmin-klockor.",
  },
  faq: {
    title: "Vanliga frågor | Skredvarsel for Garmin",
    description:
      "Svar på vanliga frågor om installation, kompatibla klockor, betalning och hur appen fungerar.",
  },
  salesConditions: {
    title: "Köpvillkor | Skredvarsel for Garmin",
    description: "Läs köpvillkoren för abonnemang på Skredvarsel for Garmin.",
  },
  privacy: {
    title: "Integritetspolicy | Skredvarsel for Garmin",
    description:
      "Läs hur skredvarsel.app behandlar personuppgifter och använder kakor.",
  },
  admin: {
    title: "Admin | Skredvarsel for Garmin",
    description:
      "Administrationssida för användar- och abonnemangsstatistik i Skredvarsel for Garmin.",
  },
} as const;
