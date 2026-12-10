const fs = require("fs");
const {
  Document, Packer, Paragraph, TextRun, AlignmentType, HeadingLevel, BorderStyle,
  PositionalTab, PositionalTabAlignment, PositionalTabRelativeTo, PositionalTabLeader,
  Table, TableRow, TableCell, WidthType, ShadingType, Header, Footer, PageNumber, LevelFormat,
  Tab, TabStopType, LeaderType,
} = require("docx");

const RIGHT_EDGE = 9638;
const LEADER = process.env.FORM ? LeaderType.UNDERSCORE : LeaderType.DOT;
const dotTab = () => new TextRun({ font: FONT, children: [new Tab()] });

const FONT = "Arial";
const ACCENT = "C2410C";
const MUTED = "5B5B6B";

// ---------- Helpers ----------
const formText = (t) => (process.env.FORM && typeof t === "string" ? t.replace(/…{3,}/g, (m) => "_".repeat(m.length * 2)) : t);
const run = (text, opts = {}) => new TextRun({ text: formText(text), font: FONT, ...opts });

const para = (children, opts = {}) =>
  new Paragraph({ children: Array.isArray(children) ? children : [run(children)], spacing: { after: 100, line: 276 }, ...opts });

const p = (text, opts = {}) => para([run(text)], opts);
const pItalic = (text) => para([run(text, { italics: true, color: MUTED, size: 19 })], { spacing: { after: 120, line: 264 } });

// Libellé suivi de pointillés jusqu'à la marge droite.
const field = (label, opts = {}) =>
  para([
    run(label ? label + " " : "", opts.bold ? { bold: true } : {}),
    // Formulaire : libellé long → la ligne à remplir passe en dessous, pleine largeur.
    ...(process.env.FORM && label && label.length > (opts.indent ? 56 : 62) ? [new TextRun({ break: 1 })] : []),
    dotTab(),
  ], {
    spacing: { after: 120, line: 276 },
    indent: opts.indent ? { left: 360 } : undefined,
    tabStops: [{ type: TabStopType.RIGHT, position: RIGHT_EDGE, leader: LEADER }],
  });

const blankLines = (n) => Array.from({ length: n }, () => field(""));

// Ligne de cases à cocher : « Libellé : ☐ a   ☐ b ».
const checks = (label, options, opts = {}) => {
  const children = [];
  if (label) children.push(run(label + " : "));
  options.forEach((o, i) => {
    children.push(run("☐ ", { font: "Segoe UI Symbol" }));
    children.push(run(o + (i < options.length - 1 ? "     " : "")));
  });
  return para(children, { spacing: { after: 120, line: 276 }, indent: opts.indent ? { left: 360 } : undefined });
};

const bullet = (text) =>
  new Paragraph({ numbering: { reference: "bullets", level: 0 }, children: [run(text)], spacing: { after: 80, line: 264 } });

const h1 = (text) => new Paragraph({ heading: HeadingLevel.HEADING_1, children: [run(text)] });
const h2 = (text) => new Paragraph({ heading: HeadingLevel.HEADING_2, children: [run(text)] });

// Encadré d'information (rappel de la loi).
const note = (texts) => {
  const width = 9638;
  return new Table({
    width: { size: width, type: WidthType.DXA },
    columnWidths: [width],
    rows: [new TableRow({
      children: [new TableCell({
        width: { size: width, type: WidthType.DXA },
        shading: { type: ShadingType.CLEAR, fill: "FFF4ED", color: "auto" },
        borders: {
          top: { style: BorderStyle.NONE, size: 0, color: "FFFFFF" },
          bottom: { style: BorderStyle.NONE, size: 0, color: "FFFFFF" },
          right: { style: BorderStyle.NONE, size: 0, color: "FFFFFF" },
          left: { style: BorderStyle.SINGLE, size: 18, color: ACCENT },
        },
        margins: { top: 100, bottom: 100, left: 180, right: 180 },
        children: texts.map((t) => new Paragraph({
          children: [run(t, { size: 19, color: "3F3F46" })],
          spacing: { after: 60, line: 264 },
        })),
      })],
    })],
  });
};

const spacer = () => new Paragraph({ children: [], spacing: { after: 60 } });

// ---------- Contenu ----------
const body = [];

// Titre
body.push(new Paragraph({
  alignment: AlignmentType.CENTER,
  spacing: { after: 60 },
  children: [run("CONTRAT DE LOCATION", { bold: true, size: 40, color: "1C1B2E" })],
}));
body.push(new Paragraph({
  alignment: AlignmentType.CENTER,
  spacing: { after: 60 },
  children: [run("Logement nu (non meublé) à usage de résidence principale", { bold: true, size: 24, color: ACCENT })],
}));
body.push(new Paragraph({
  alignment: AlignmentType.CENTER,
  spacing: { after: 240 },
  border: { bottom: { style: BorderStyle.SINGLE, size: 6, color: ACCENT, space: 8 } },
  children: [run("Soumis au titre Ier de la loi n° 89-462 du 6 juillet 1989 — conforme au contrat type du décret n° 2015-587 du 29 mai 2015", { size: 18, color: MUTED })],
}));

body.push(pItalic("Le régime de droit commun en matière de baux d'habitation est défini principalement par la loi n° 89-462 du 6 juillet 1989 tendant à améliorer les rapports locatifs. L'ensemble de ces dispositions étant d'ordre public, elles s'imposent aux parties qui ne peuvent pas y renoncer. Les mentions précédées de « le cas échéant » ne sont à compléter que si elles s'appliquent."));

// I. Parties
body.push(h1("I. Désignation des parties"));
body.push(p("Le présent contrat est conclu entre les soussignés :"));
body.push(h2("Le bailleur"));
body.push(field("Nom et prénom, ou dénomination :"));
body.push(field("Domicile ou siège social :"));
body.push(checks("Qualité", ["personne physique", "société civile familiale (parents et alliés jusqu'au 4e degré)", "autre personne morale"]));
body.push(field("Adresse électronique (facultatif) :"));
body.push(p("désigné(s) ci-après « le bailleur » ;"));
body.push(h2("Le cas échéant, le mandataire du bailleur"));
body.push(field("Nom ou raison sociale et adresse :"));
body.push(field("Activité exercée :"));
body.push(field("N° et lieu de délivrance de la carte professionnelle :"));
body.push(field("Nom et adresse du garant :"));
body.push(h2("Le(s) locataire(s)"));
body.push(field("Nom et prénom :"));
body.push(field("Adresse électronique (facultatif) :"));
body.push(field("Nom et prénom :"));
body.push(field("Adresse électronique (facultatif) :"));
body.push(p("désigné(s) ci-après « le locataire » ;"));
body.push(p("Il a été convenu ce qui suit :", { spacing: { before: 120, after: 120 } }));

// II. Objet
body.push(h1("II. Objet du contrat"));
body.push(p("Le présent contrat a pour objet la location d'un logement ainsi déterminé :"));
body.push(h2("A. Consistance du logement"));
body.push(field("Localisation (adresse, bâtiment, escalier, étage, porte) :"));
body.push(field(""));
body.push(field("Identifiant fiscal du logement (le cas échéant) :"));
body.push(checks("Type d'habitat", ["immeuble collectif", "individuel"]));
body.push(checks("Régime juridique de l'immeuble", ["monopropriété", "copropriété"]));
body.push(checks("Période de construction", ["avant 1949", "1949 à 1974", "1975 à 1989", "1989 à 2005", "depuis 2005"]));
body.push(field("Surface habitable (m²) :"));
body.push(field("Nombre de pièces principales :"));
body.push(checks("Autres parties du logement (le cas échéant)", ["grenier", "comble", "terrasse", "balcon", "loggia", "jardin", "autre"]));
body.push(field("Précisions :", { indent: true }));
body.push(field("Éléments d'équipement du logement (cuisine équipée, installations sanitaires…) :"));
body.push(field(""));
body.push(checks("Production de chauffage", ["individuelle", "collective"]));
body.push(field("Si collective, modalités de répartition de la consommation du locataire :", { indent: true }));
body.push(checks("Production d'eau chaude sanitaire", ["individuelle", "collective"]));
body.push(field("Si collective, modalités de répartition de la consommation du locataire :", { indent: true }));
body.push(checks("Classe de performance énergétique (DPE)", ["A", "B", "C", "D", "E", "F", "G"]));
body.push(p("Montant estimé des dépenses annuelles d'énergie pour un usage standard :", { keepNext: true, spacing: { after: 60, line: 276 } }));
body.push(field("Montant minimum (€) :", { indent: true }));
body.push(field("Montant maximum (€) :", { indent: true }));
body.push(field("Année de référence des prix de l'énergie :", { indent: true }));
body.push(note([
  "Rappel : pour être décent, un logement doit atteindre un niveau minimal de performance énergétique. Les logements classés G ne peuvent plus être proposés à la location depuis le 1er janvier 2025 ; ce sera le cas des logements classés F à compter du 1er janvier 2028 et des logements classés E à compter du 1er janvier 2034 (France métropolitaine).",
  "Le loyer des logements classés F ou G ne peut faire l'objet d'aucune révision, majoration ou réévaluation.",
]));
body.push(spacer());
body.push(h2("B. Destination des locaux"));
body.push(checks("", ["usage d'habitation", "usage mixte professionnel et d'habitation"]));
body.push(h2("C. Le cas échéant, locaux et équipements accessoires à usage privatif du locataire"));
body.push(checks("", ["cave", "parking", "garage", "autre"]));
body.push(field("Désignation (n° de lot, emplacement) :"));
body.push(h2("D. Le cas échéant, locaux, parties, équipements et accessoires à usage commun"));
body.push(checks("", ["garage à vélos", "ascenseur", "espaces verts", "aire de jeux", "laverie", "local à poubelles", "gardiennage"]));
body.push(field("Autres prestations et services collectifs :"));
body.push(h2("E. Le cas échéant, équipement d'accès aux technologies de l'information et de la communication"));
body.push(checks("", ["raccordement à la fibre optique", "antenne TV collective", "autre"]));
body.push(field("Précisions :", { indent: true }));

// III. Durée
body.push(h1("III. Date de prise d'effet et durée du contrat"));
body.push(field("A. Date de prise d'effet du contrat :", { bold: true }));
body.push(para([run("B. Durée du contrat :", { bold: true })]));
body.push(checks("", ["3 ans (bailleur personne physique ou société civile familiale)", "6 ans (bailleur personne morale)"], { indent: true }));
body.push(checks("", ["durée réduite, d'au moins un an (article 11 de la loi du 6 juillet 1989)"], { indent: true }));
body.push(field("Durée :", { indent: true }));
body.push(field("C. Le cas échéant, événement précis et raison familiale ou professionnelle justifiant la durée réduite :", { bold: true }));
body.push(field(""));
body.push(note([
  "En l'absence de proposition de renouvellement du contrat, celui-ci est, à son terme, reconduit tacitement pour 3 ou 6 ans et dans les mêmes conditions.",
  "Le locataire peut mettre fin au bail à tout moment, après avoir donné congé (préavis de trois mois, réduit à un mois dans les cas prévus par la loi, notamment en zone tendue).",
  "Le bailleur ne peut mettre fin au bail qu'à son échéance et après avoir donné congé six mois à l'avance, soit pour reprendre le logement afin de l'occuper lui-même ou d'y loger un proche, soit pour le vendre, soit pour un motif sérieux et légitime.",
]));
body.push(spacer());

// IV. Conditions financières
body.push(h1("IV. Conditions financières"));
body.push(p("Les parties conviennent des conditions financières suivantes :"));
body.push(h2("A. Loyer"));
body.push(para([run("1° Fixation du loyer initial", { bold: true })]));
body.push(field("a) Montant du loyer mensuel, hors charges (en chiffres) :"));
body.push(field("En lettres :", { indent: true }));
body.push(para([run("b) Le cas échéant, modalités particulières de fixation initiale du loyer applicables dans certaines zones tendues :")]));
body.push(checks("Le loyer est soumis au décret fixant annuellement le montant maximum d'évolution des loyers à la relocation", ["oui", "non"], { indent: true }));
body.push(checks("Le loyer est soumis au loyer de référence majoré fixé par arrêté préfectoral", ["oui", "non"], { indent: true }));
body.push(field("Montant du loyer de référence (€/m²) :", { indent: true }));
body.push(field("Montant du loyer de référence majoré (€/m²) :", { indent: true }));
body.push(field("Le cas échéant, complément de loyer (€) :", { indent: true }));
body.push(field("Caractéristiques du logement justifiant le complément de loyer :", { indent: true }));
body.push(para([run("c) Le cas échéant, informations relatives au loyer du dernier locataire (obligatoires si le précédent locataire a quitté le logement moins de dix-huit mois avant la signature du bail) :")], { keepNext: true }));
body.push(field("Montant du dernier loyer acquitté par le précédent locataire (€) :", { indent: true }));
body.push(field("Date de versement :", { indent: true }));
body.push(field("Date de la dernière révision du loyer :", { indent: true }));
body.push(para([run("2° Le cas échéant, modalités de révision", { bold: true })], { spacing: { before: 120, after: 100 } }));
body.push(field("a) Date de révision (à défaut, date anniversaire du contrat) :"));
body.push(field("b) Trimestre de référence de l'IRL et valeur :"));
body.push(note([
  "Le loyer peut être révisé une fois par an, à la date indiquée ci-dessus, dans la limite de la variation de l'indice de référence des loyers (IRL) publié par l'INSEE : nouveau loyer = loyer en cours × (IRL du même trimestre de l'année / IRL de référence).",
  "Le bailleur dispose d'un délai d'un an à compter de la date de révision pour la demander ; passé ce délai, il est réputé y avoir renoncé pour l'année écoulée. La révision prend effet à la date de la demande, sans effet rétroactif.",
]));
body.push(spacer());
body.push(h2("B. Charges récupérables"));
body.push(checks("1. Modalité de règlement", ["provisions sur charges avec régularisation annuelle", "paiement périodique des charges sans provision", "forfait de charges (colocation uniquement)"]));
body.push(field("2. Le cas échéant, montant mensuel des provisions sur charges ou du forfait de charges (€) :"));
body.push(field("3. Le cas échéant, en cas de colocation, modalités de révision du forfait de charges :"));
body.push(note([
  "Les charges récupérables sont celles dont la liste est fixée par le décret n° 87-713 du 26 août 1987. En cas de provisions, la régularisation est faite chaque année : le bailleur communique au locataire, un mois avant, le décompte par nature de charges, et tient les pièces justificatives à sa disposition pendant six mois.",
]));
body.push(spacer());
body.push(h2("C. Le cas échéant, contribution pour le partage des économies de charges"));
body.push(field("Montant et durée de la participation du locataire restant à courir au jour de la signature :"));
body.push(field("Éléments propres à justifier les travaux réalisés donnant lieu à cette contribution :"));
body.push(h2("D. Le cas échéant, en cas de colocation, assurance souscrite par le bailleur pour le compte des colocataires"));
body.push(checks("Souscription", ["oui", "non"]));
body.push(field("Montant total annuel récupérable au titre de l'assurance (€) :"));
body.push(field("Montant récupérable par douzième (€) :"));
body.push(h2("E. Modalités de paiement"));
body.push(field("Périodicité du paiement :"));
body.push(checks("Paiement", ["à échoir (en début de période)", "à terme échu (en fin de période)"]));
body.push(field("Date ou période de paiement (ex. : le 5 de chaque mois) :"));
body.push(field("Le cas échéant, lieu et mode de paiement :"));
body.push(para([run("Le cas échéant, montant total dû à la première échéance de paiement pour une période complète de location :")], { keepNext: true }));
const amountTable = () => {
  const w1 = 6638, w2 = 3000, total = w1 + w2;
  const cell = (text, w, opts = {}) => new TableCell({
    width: { size: w, type: WidthType.DXA },
    shading: opts.fill ? { type: ShadingType.CLEAR, fill: opts.fill, color: "auto" } : undefined,
    margins: { top: 80, bottom: 80, left: 140, right: 140 },
    children: [new Paragraph({ alignment: opts.right ? AlignmentType.RIGHT : AlignmentType.LEFT, children: [run(text, { bold: !!opts.bold, size: 20 })] })],
  });
  const rows = [
    ["Loyer (hors charges)", "………………… €"],
    ["Charges récupérables", "………………… €"],
    ["Le cas échéant, contribution pour le partage des économies de charges", "………………… €"],
    ["Le cas échéant, assurance récupérable pour le compte des colocataires", "………………… €"],
  ].map(([a, b]) => new TableRow({ children: [cell(a, w1), cell(b, w2, { right: true })] }));
  rows.push(new TableRow({ children: [cell("Total", w1, { bold: true, fill: "FFF4ED" }), cell("………………… €", w2, { bold: true, right: true, fill: "FFF4ED" })] }));
  return new Table({ width: { size: total, type: WidthType.DXA }, columnWidths: [w1, w2], rows });
};
body.push(amountTable());
body.push(spacer());
body.push(h2("F. Le cas échéant, exclusivement lors d'un renouvellement de contrat, réévaluation d'un loyer manifestement sous-évalué"));
body.push(field("Montant de la hausse ou de la baisse de loyer mensuelle (€) :"));
body.push(checks("Modalité d'application annuelle de la hausse", ["par tiers", "par sixième"]));

// V. Travaux
body.push(h1("V. Travaux"));
body.push(field("A. Le cas échéant, montant et nature des travaux d'amélioration ou de mise en conformité avec les caractéristiques de décence effectués depuis la fin du dernier contrat de location ou depuis le dernier renouvellement :"));
body.push(field(""));
body.push(field("B. Le cas échéant, majoration du loyer en cours de bail consécutive à des travaux d'amélioration entrepris par le bailleur (nature des travaux, modalités d'exécution, délai de réalisation, montant de la majoration) :"));
body.push(field(""));
body.push(field("C. Le cas échéant, diminution de loyer en cours de bail consécutive à des travaux entrepris par le locataire (durée de la diminution et, en cas de départ anticipé, modalités de dédommagement sur justification des dépenses) :"));
body.push(field(""));

// VI. Garanties
body.push(h1("VI. Garanties"));
body.push(field("Le cas échéant, montant du dépôt de garantie (en chiffres) :"));
body.push(field("En lettres :", { indent: true }));
body.push(note([
  "Le dépôt de garantie ne peut être supérieur à un mois de loyer, hors charges. Il est restitué dans un délai maximal d'un mois à compter de la remise des clés lorsque l'état des lieux de sortie est conforme à l'état des lieux d'entrée, et de deux mois dans le cas contraire, déduction faite des sommes restant dues au bailleur et justifiées. À défaut de restitution dans ces délais, le montant dû est majoré d'une somme égale à 10 % du loyer mensuel hors charges pour chaque période mensuelle commencée en retard.",
]));
body.push(spacer());
body.push(checks("Le cas échéant, cautionnement", ["acte de cautionnement annexé au présent contrat", "garantie Visale (visa annexé)"]));

// VII. Solidarité
body.push(h1("VII. Clause de solidarité (le cas échéant)"));
body.push(p("En cas de pluralité de locataires (colocation, époux ou partenaires liés par un pacte civil de solidarité), les locataires sont tenus solidairement et indivisiblement de l'exécution des obligations du présent contrat, notamment du paiement des loyers, des charges et des éventuelles réparations locatives."));
body.push(p("La solidarité d'un colocataire qui a donné congé, ainsi que celle de la personne qui s'est portée caution pour lui, cesse au plus tard six mois après la date d'effet de son congé lorsqu'un nouveau colocataire figure au bail. À défaut, elle s'éteint au plus tard à l'expiration de ce même délai de six mois."));

// VIII. Clause résolutoire
body.push(h1("VIII. Clause résolutoire"));
body.push(p("Le présent contrat sera résilié de plein droit, sans qu'il soit besoin de faire ordonner cette résolution en justice :"));
body.push(bullet("à défaut de paiement de tout ou partie du loyer ou des charges aux termes convenus, ou en cas de non-versement du dépôt de garantie, six semaines après un commandement de payer demeuré infructueux ;"));
body.push(bullet("à défaut pour le locataire de justifier d'une assurance contre les risques locatifs, un mois après un commandement demeuré infructueux ;"));
body.push(bullet("en cas de troubles de voisinage constatés par une décision de justice passée en force de chose jugée."));

// IX. Honoraires
body.push(h1("IX. Le cas échéant, honoraires de location"));
body.push(h2("A. Dispositions applicables"));
body.push(p("Conformément au I de l'article 5 de la loi du 6 juillet 1989, la rémunération des personnes mandatées pour se livrer ou prêter leur concours à l'entremise ou à la négociation d'une mise en location est à la charge exclusive du bailleur, à l'exception des honoraires liés à la visite du preneur, à la constitution de son dossier, à la rédaction du bail et à l'établissement de l'état des lieux d'entrée. Le montant toutes taxes comprises imputé au locataire pour ces prestations ne peut excéder celui imputé au bailleur et demeure inférieur ou égal à des plafonds par mètre carré de surface habitable fixés par voie réglementaire."));
body.push(field("Plafond applicable aux prestations de visite, de constitution du dossier et de rédaction du bail (€/m²) :"));
body.push(field("Plafond applicable à l'établissement de l'état des lieux d'entrée (€/m²) :"));
body.push(h2("B. Détail et répartition des honoraires"));
body.push(para([run("À la charge du bailleur :", { bold: true })]));
body.push(field("Visite, constitution du dossier, rédaction du bail (€ TTC) :", { indent: true }));
body.push(field("État des lieux d'entrée (€ TTC) :", { indent: true }));
body.push(field("Autres prestations (€ TTC) :", { indent: true }));
body.push(para([run("À la charge du locataire :", { bold: true })]));
body.push(field("Visite, constitution du dossier, rédaction du bail (€ TTC) :", { indent: true }));
body.push(field("État des lieux d'entrée (€ TTC) :", { indent: true }));

// X. Autres conditions
body.push(h1("X. Autres conditions particulières"));
body.push(p("Le locataire est tenu de s'assurer contre les risques dont il doit répondre en sa qualité de locataire et d'en justifier lors de la remise des clés, puis chaque année à la demande du bailleur."));
body.push(...blankLines(5));

// XI. Annexes
body.push(h1("XI. Annexes"));
body.push(p("Sont annexées et jointes au présent contrat les pièces suivantes :"));
const annexes = [
  "A. Le cas échéant, un extrait du règlement de copropriété concernant la destination de l'immeuble, la jouissance et l'usage des parties privatives et communes, et précisant la quote-part afférente au lot loué dans chacune des catégories de charges",
  "B. Un dossier de diagnostic technique comprenant : le diagnostic de performance énergétique ; le constat de risque d'exposition au plomb (immeubles construits avant le 1er janvier 1949) ; le cas échéant, l'état mentionnant l'absence ou la présence d'amiante (permis de construire délivré avant le 1er juillet 1997) ; l'état de l'installation intérieure d'électricité et de gaz (installations de plus de quinze ans) ; l'état des risques ; le cas échéant, le diagnostic bruit (zones de bruit des aérodromes)",
  "C. Une notice d'information relative aux droits et obligations des locataires et des bailleurs (arrêté du 29 mai 2015)",
  "D. Un état des lieux d'entrée, établi lors de la remise des clés",
  "E. Le cas échéant, l'autorisation préalable de mise en location",
  "F. Le cas échéant, les références aux loyers habituellement constatés dans le voisinage pour des logements comparables",
  "G. Le cas échéant, l'acte de cautionnement ou le visa Visale",
];
annexes.forEach((a) => body.push(para([run("☐ ", { font: "Segoe UI Symbol" }), run(a)], { spacing: { after: 100, line: 264 }, indent: { left: 360, hanging: 360 } })));

// Signatures
body.push(new Paragraph({
  spacing: { before: 360, after: 120 },
  keepNext: true,
  tabStops: [
    { type: TabStopType.LEFT, position: 6000, leader: LEADER },
    { type: TabStopType.RIGHT, position: RIGHT_EDGE, leader: LEADER },
  ],
  children: [run("Fait et signé à "), dotTab(), run(" le "), dotTab()],
}));
body.push(p("En autant d'exemplaires originaux que de signataires, dont un remis à chacun.", { keepNext: true }));

const signTable = () => {
  const w = 4819;
  const none = { style: BorderStyle.NONE, size: 0, color: "FFFFFF" };
  const cell = (title, sub) => new TableCell({
    width: { size: w, type: WidthType.DXA },
    borders: { top: { style: BorderStyle.SINGLE, size: 6, color: "BDBDC7" }, bottom: { style: BorderStyle.SINGLE, size: 6, color: "BDBDC7" }, left: { style: BorderStyle.SINGLE, size: 6, color: "BDBDC7" }, right: { style: BorderStyle.SINGLE, size: 6, color: "BDBDC7" } },
    margins: { top: 120, bottom: 120, left: 160, right: 160 },
    children: [
      new Paragraph({ children: [run(title, { bold: true, size: 20 })], spacing: { after: 40 } }),
      new Paragraph({ children: [run(sub, { italics: true, size: 17, color: MUTED })], spacing: { after: 1500 } }),
    ],
  });
  return new Table({
    width: { size: w * 2, type: WidthType.DXA },
    columnWidths: [w, w],
    rows: [new TableRow({ cantSplit: true, children: [
      cell("Le bailleur (ou son mandataire)", "Signature précédée de la mention « Lu et approuvé »"),
      cell("Le(s) locataire(s)", "Signature(s) précédée(s) de la mention « Lu et approuvé »"),
    ] })],
  });
};
body.push(signTable());

// ---------- Document ----------
const doc = new Document({
  creator: "",
  title: "Contrat de location — logement nu",
  styles: {
    default: { document: { run: { font: FONT, size: 21, color: "1C1B2E" } } },
    paragraphStyles: [
      { id: "Heading1", name: "Heading 1", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 26, bold: true, color: ACCENT, allCaps: true },
        paragraph: { spacing: { before: 360, after: 140 }, keepNext: true, outlineLevel: 0,
          border: { bottom: { style: BorderStyle.SINGLE, size: 4, color: "F3C4B0", space: 4 } } } },
      { id: "Heading2", name: "Heading 2", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 22, bold: true, color: "1C1B2E" },
        paragraph: { spacing: { before: 200, after: 100 }, keepNext: true, outlineLevel: 1 } },
    ],
  },
  numbering: {
    config: [{ reference: "bullets", levels: [{ level: 0, format: LevelFormat.BULLET, text: "–", alignment: AlignmentType.LEFT,
      style: { paragraph: { indent: { left: 720, hanging: 360 } } } }] }],
  },
  sections: [{
    properties: { page: { size: { width: 11906, height: 16838 }, margin: { top: 1134, bottom: 1134, left: 1134, right: 1134 } } },
    headers: { default: new Header({ children: [new Paragraph({ alignment: AlignmentType.RIGHT, children: [run("Contrat de location — logement nu", { size: 16, color: MUTED })] })] }) },
    footers: { default: new Footer({ children: [new Paragraph({
      tabStops: [{ type: TabStopType.RIGHT, position: RIGHT_EDGE }],
      children: [
        run("Paraphes — bailleur : ________   locataire(s) : ________", { size: 16, color: MUTED }),
        new TextRun({ font: FONT, size: 16, color: MUTED, children: [new Tab(), "Page ", PageNumber.CURRENT, " / ", PageNumber.TOTAL_PAGES] }),
      ],
    })] }) },
    children: body,
  }],
});

Packer.toBuffer(doc).then((buf) => {
  fs.writeFileSync(process.argv[2], buf);
  console.log("ok", process.argv[2]);
});
