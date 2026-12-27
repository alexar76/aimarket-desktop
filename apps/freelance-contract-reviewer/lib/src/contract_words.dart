/// Words that are capitalized in contracts without being anybody's name. Kept in lower case; the search for names also
/// treats any word that the same contract writes in lower case as an ordinary word.
library;

Set<String> _words(String text) => text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toSet();

final contractWords = _words('''
a about above acceptance access account action addendum additional address advance affiliate after agency agent aggregate
agreement all also amendment amount an and annex any appendix applicable approval arbitration are article articles as
assign assignment at attachment attorney audit authority authorized background bank base based be before below benefit
between bill breach business but by cancellation case cause change changes city claim clause client clients code
commencement commercial commission company compensation competition compete completion compliance conditions confidential
confidentiality conflict consent consequential consideration consultant consulting contact contract contractor
contractors controller copyright corporation cost costs counterparts country court courts creation creator currency
customer damages data date day days default defect definition definitions deliverable deliverables delivery deposit
description design designer details determination developer development director disclosing disclosure dispute disputes
document documents due duration duties during each early effect effective either electronic email employee employer
employment end enforceability engagement engineer entire error event exclusive exclusivity execution exhibit expense
expenses expiration fee fees final first following for force form founder freelance freelancer from full further general
good governing government grant gross guarantee hereby herein hereinafter hereof hereto hereunder hold holder hour hourly
hours however if in including income indemnification indemnify indemnity independent information initial injunctive
insurance intellectual interest international invoice invoices invoicing ip is it item its joint jurisdiction jury kill
language late law laws legal letter liability license licence licensee licensor limit limitation limitations limited loss
maintenance majeure manager master material materials may mediation member milestone milestones miscellaneous modification
month monthly moral must mutual name net no non non-compete non-disclosure non-solicitation none not note notice notices
notwithstanding now number obligation obligations of office officer on one or oral order other otherwise our out overtime
owner ownership paid parties partner partners party patent pay payable payment payments penalties penalty per performance
period person personal phone plan policy portfolio preamble preliminary president price prices prior privacy procedure
processing processor product products professional program project projects property provider provided provision provisions
purchase purpose purposes quality quarter rate rates receiving recital recitals recipient reference registered registration
regulation relationship release remedies remedy renewal rent report representation representations representative request
requirements responsibilities responsible restriction restrictions restrictive retainer review revision revisions right
rights risk royalties royalty rules sale sales schedule scope second section sections security seller series service
services settlement several severability shall should signature signatures signed since site software solicitation sole
solely source sow specification specifications staff standard start state statement states subcontractor subcontractors
subject such supplier support survival system tax taxes team technical technology telephone template term terminate
termination terms territory test testing that the their then there these they third this those through time title to total
trade trademark trademarks training transfer under unless until upon use user vat venue version void waiver warranties
warranty we website week weekly weeks when whereas where which whole will with within without witness work workday works
working world worldwide writing written year yearly years you your
monday tuesday wednesday thursday friday saturday sunday january february march april june july august september october
november december
english spanish russian german french european american british canadian federal national
esq mr mrs ms dr prof sr jr
civil chief operating executive financial whereof neither nor payments every some many most several such still again
please thank hello hi dear regards best sincerely because while after although even once where why how what who yes
kickoff deliver email won can could would isn aren doesn didn don hasn haven wasn weren couldn wouldn shouldn
mail e-mail tel fax ein ssn tin vat nif cif dni nie bic account number house labour labor
api ui ux seo html css json pdf crm erp nda msa dpa gdpr ccpa hipaa eula saas sla kpi ios android web net iso eod cob
usd eur gbp chf rub cad aud jpy cny usdt usdc btc eth ach swift sepa iban bic wire paypal visa mastercard

a al alcance anexo antes anticipo arbitraje artículo artículos aceptación acuerdo ambas aplicable aviso autónomo base
beneficio buena calidad calendario cancelación causa cesión cláusula cláusulas cliente código comercial competencia
compensación con condiciones confidencial confidencialidad contratante contratista contrato correcciones cuenta cumplimiento
daños datos de declaraciones definiciones del derecho derechos desarrollo diseño disposiciones documento duración días
efectiva el ella ellos empresa en encargo entrega entregables entre este esta estos estas exclusividad extinción factura
facturas fecha firma firmado forma fuerza garantía garantías gastos generales honorarios impuestos incumplimiento
indemnización independiente información intelectual iva jurisdicción la las ley leyes licencia limitación lo los lugar
mayor modificaciones moneda no nombre notificación notificaciones número objeto obligaciones pago pagos para parte partes
penalización período plazo por precio precios presente prestador primera primero programa propiedad protección proveedor
proyecto reunidos resolución responsabilidad revisión revisiones segunda segundo según servicio servicios si sin software
subcontratación sus tarifa terminación terceros tercera total trabajo trabajos tribunales un una vigencia
prestación teléfono correo dirección domicilio nif cif dni nie firmado representante legal civil código real decreto
lunes martes miércoles jueves viernes sábado domingo enero febrero marzo abril mayo junio julio agosto septiembre octubre
noviembre diciembre don doña

abnahme abschluss absatz anlage anschrift arbeit auftrag auftraggeber auftraggebers auftragnehmer auftragnehmers beginn bei bis
das datum dem den der des deutschland die dienstleistung dienstleistungen dieser dieses durch ein eine einen einer euro firma
frist für gegenstand gerichtsstand geheimhaltung haftung honorar im in ist jahr jahre kündigung laufzeit leistung leistungen
lieferung mit monat monate nach name nutzungsrechte nutzungsrecht ort partei parteien person preis projekt recht rechnung
rechnungen rechte rechts schriftform seite steuer steuern tag tage tagen umsatzsteuer und unterschrift urheberrecht vergütung
verfügung vertrag vertrags vertraulichkeit verzug von werden wird woche wochen zahlung zahlungen zu zum zur zwischen herr frau
januar februar märz mai juni juli oktober dezember montag dienstag mittwoch donnerstag freitag

le les du des et au aux un une ce cette contrat prestation prestations prestataire société facture facturation paiement prix
délai livraison propriété intellectuelle confidentialité résiliation droit droits loi article parties partie objet durée
responsabilité juridiction signature fait à entre pour par sur dans madame monsieur

austria australia belgium brazil britain bulgaria california canada china colombia croatia cyprus czech delaware denmark
england estonia europe finland florida france georgia germany greece hungary iceland illinois india ireland israel italy
japan latvia lithuania luxembourg malta massachusetts mexico netherlands nevada norway poland portugal romania russia
scotland serbia singapore slovakia slovenia spain sweden switzerland texas turkey ukraine union united kingdom republic
america usa uk eu us uae wales washington wyoming
alemania argentina austria brasil bélgica chile españa estados europa europea francia irlanda italia méxico perú polonia
reino república suiza unidos unido unión
''');

/// Two-word jurisdictions whose words alone could be part of a name.
const jurisdictions = ['new york', 'new jersey', 'new zealand', 'hong kong', 'czech republic', 'costa rica', 'united arab emirates'];

/// Beginnings of Russian contract words: the endings change with the case.
final contractStems = _words('''
адрес тел телефон почт эл возмездн применим реквизит уважаем спасибо здравствуйт
аванс автор агент акт арбитраж банк без более в вправе все встреч выполн генеральн глав гонорар гражданск данн дата дат
действ день директор дн договор документ должен дополнительн другие его если задани задат заказ заключ законодательств
защит заявк и из извещен изменени иные индивидуальн интеллектуальн информаци исключительн исполн использован итог их к
каждая качеств код кодекс количеств коммерческ конфиденциальн лиценз лиц материал место месяц моральн на названи
налог настоящ не недел недейств недостат неустойк ни номер о об обеспеч обстоятельств обязанн обязательств обществ
один ограничени оказан оплат оптов ответственн отчет отчёт от оферт пеня передач период персональн по под подпис
подряд покупател поставк поставщик последн права право предмет предоставлен предоплат предприниматель представител
претензи при приемк приёмк прилож принят проект проч программн продавец продукт просроч прав работ разглаш раздел
разработ расторжени расход расчет расчёт реквизит результат руководител с сайт санкци своевременн связ сдач слуг
служебн собственност согласи согласован соглашени состав спецификаци спор срок ставк стат стоимост сторон сумм суд
так тайн территори техническ товар также только требовани у убытк уведомлени услови услуг устав устран уступк утвержд
участник учет учёт файл физическ форм форс-мажор целью цен част что штраф экземпляр электронн этап юридическ я является
январ феврал март апрел май мая июн июл август сентябр октябр ноябр декабр
понедельник вторник сред четверг пятниц суббот воскресень
российск росси федераци рф казахстан беларус украин грузи армени герман испани кипр серби европ союз республик
ооо ип ао пао зао инн кпп огрн огрнип бик ндс усн гк ук тз руб
''');
