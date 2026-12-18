import 'package:material_ui/material_ui.dart';
import 'models.dart';

class CanvasTemplate {
  final String id, title, discipline, description;
  final IconData icon;
  final List<TemplatePage> pages;
  const CanvasTemplate(
    this.id,
    this.title,
    this.discipline,
    this.description,
    this.icon,
    this.pages,
  );
  List<Sheet> createPages() => pages
      .asMap()
      .entries
      .map((e) => e.value.build(discipline, e.key + 1, pages.length))
      .toList();
}

class TemplatePage {
  final String title, subtitle;
  final List<String> sections;
  final String layout;
  final List<String> columns;
  const TemplatePage(
    this.title,
    this.subtitle,
    this.sections, {
    this.layout = 'sections',
    this.columns = const [],
  });
  Sheet build(String discipline, int index, int count) {
    const brown = 0xFF402C24,
        accent = 0xFFA75036,
        lineColor = 0xFFE6D8C9,
        mutedColor = 0xFF8C7768;
    final guides = <Mark>[];
    void text(
      String value,
      double x,
      double y, {
      double size = 13,
      double maxWidth = 570,
      int color = brown,
      bool bold = false,
    }) => guides.add(
      Mark(
        'Text',
        color,
        1,
        [Offset(x, y)],
        text: value,
        fontSize: size,
        textWidth: maxWidth,
        bold: bold,
      ),
    );
    void line(
      double x,
      double y,
      double x2,
      double y2, {
      int color = lineColor,
      double width = 1,
    }) =>
        guides.add(Mark('Line', color, width, [Offset(x, y), Offset(x2, y2)]));
    void box(double x, double y, double w, double h) => guides.add(
      Mark('Rectangle', lineColor, 1, [Offset(x, y), Offset(x + w, y + h)]),
    );
    text(
      'INKWELL  /  ${discipline.toUpperCase()}',
      40,
      28,
      size: 10,
      color: accent,
      bold: true,
    );
    text(title, 40, 62, size: 29, bold: true);
    text(subtitle, 40, 108, size: 12, color: mutedColor);
    line(50, 153, 650, 153, color: accent, width: 1.5);
    text('TOPIC / COURSE', 40, 162, size: 9, color: mutedColor, bold: true);
    line(164, 189, 445, 189);
    text('DATE', 463, 162, size: 9, color: mutedColor, bold: true);
    line(512, 189, 650, 189);
    if (layout == 'table') {
      text(sections.first, 40, 208, size: 14, bold: true, color: accent);
      final width = 600 / columns.length;
      box(50, 255, 600, 430);
      for (var i = 1; i < columns.length; i++) {
        line(50 + width * i, 255, 50 + width * i, 685);
      }
      for (var i = 1; i <= 9; i++) {
        line(50, 255 + i * 43, 650, 255 + i * 43);
      }
      for (var i = 0; i < columns.length; i++) {
        text(
          columns[i],
          50 + width * i,
          261,
          size: 10,
          maxWidth: width - 18,
          bold: true,
        );
      }
      text(
        sections.length > 1 ? sections[1] : 'NOTES & FOLLOW-UP',
        40,
        715,
        size: 12,
        bold: true,
        color: accent,
      );
      for (double y = 765; y < 920; y += 32) {
        line(50, y, 650, y);
      }
    } else if (layout == 'cornell') {
      text('CUES & QUESTIONS', 40, 212, size: 11, bold: true, color: accent);
      text(
        'NOTES & CONNECTIONS',
        218,
        212,
        size: 11,
        bold: true,
        color: accent,
      );
      line(213, 249, 213, 770);
      line(50, 770, 650, 770);
      for (double y = 281; y < 770; y += 32) {
        line(50, y, 650, y);
      }
      text('IN MY OWN WORDS', 40, 790, size: 11, bold: true, color: accent);
      for (double y = 841; y < 932; y += 32) {
        line(50, y, 650, y);
      }
    } else if (layout == 'diagram') {
      text(sections.first, 40, 210, size: 12, bold: true, color: accent);
      box(50, 255, 600, 310);
      for (double x = 66; x < 650; x += 20) {
        for (double y = 273; y < 560; y += 20) {
          guides.add(Mark('Pen', lineColor, 1, [Offset(x, y)]));
        }
      }
      final rest = sections.skip(1).toList();
      final h = 330 / rest.length;
      for (var i = 0; i < rest.length; i++) {
        final y = 590 + i * h;
        text(rest[i], 40, y, size: 12, bold: true, color: accent);
        for (double ly = y + 48; ly < y + h - 8; ly += 29) {
          line(50, ly, 650, ly);
        }
      }
    } else {
      final height = 695 / sections.length;
      for (var i = 0; i < sections.length; i++) {
        final y = 213 + i * height;
        text(
          '${(i + 1).toString().padLeft(2, '0')}  ${sections[i]}',
          40,
          y,
          size: 12,
          bold: true,
          color: accent,
        );
        for (double ly = y + 48; ly < y + height - 10; ly += 31) {
          line(50, ly, 650, ly);
        }
      }
    }
    line(50, 945, 650, 945);
    text(
      'A LITTLE STRUCTURE. MORE ROOM TO THINK.',
      40,
      950,
      size: 8,
      color: mutedColor,
    );
    text('$index / $count', 590, 950, size: 9, color: accent);
    return Sheet(paper: 'Blank', guides: guides);
  }
}

const canvasTemplates = <CanvasTemplate>[
  CanvasTemplate(
    'eng-problem',
    'Problem-solving studio',
    'Engineering',
    'Work from givens to a checked solution, with space for diagrams, derivations, units, and assumptions.',
    Icons.engineering_outlined,
    [
      TemplatePage(
        'Problem-solving studio',
        'Define the problem before reaching for the formula.',
        [
          'GIVENS & UNKNOWNS',
          'ASSUMPTIONS & MODEL',
          'WORKING & DERIVATION',
          'UNITS, CHECKS & FINAL RESULT',
        ],
      ),
      TemplatePage(
        'Sketch the system',
        'Make the invisible assumptions visible.',
        [
          'SYSTEM / FREE-BODY DIAGRAM',
          'BOUNDARY CONDITIONS & CONSTRAINTS',
          'SANITY CHECK & ALTERNATIVE METHOD',
        ],
        layout: 'diagram',
      ),
    ],
  ),
  CanvasTemplate(
    'eng-lab',
    'Lab notebook',
    'Engineering',
    'A repeatable experiment log with measurements, units, uncertainty, and conclusions.',
    Icons.science_outlined,
    [
      TemplatePage(
        'Plan the experiment',
        'Record enough detail for someone else to reproduce it.',
        [
          'AIM & HYPOTHESIS',
          'APPARATUS & SETUP',
          'PROCEDURE & VARIABLES',
          'SAFETY NOTES & LIMITATIONS',
        ],
      ),
      TemplatePage(
        'Observe & calculate',
        'Keep raw readings separate from interpretation.',
        ['OBSERVATION LOG', 'CALCULATIONS, UNCERTAINTY & CONCLUSION'],
        layout: 'table',
        columns: ['Trial', 'Input / unit', 'Output / unit', 'Uncertainty'],
      ),
    ],
  ),
  CanvasTemplate(
    'eng-design',
    'Design review canvas',
    'Engineering',
    'Compare design options and map requirements, trade-offs, tests, and revisions.',
    Icons.architecture_outlined,
    [
      TemplatePage(
        'Design review',
        'A clear decision starts with clear constraints.',
        [
          'REQUIREMENTS & SUCCESS CRITERIA',
          'CONCEPT SKETCH & INTERFACES',
          'TRADE-OFFS & CHOSEN APPROACH',
        ],
        layout: 'diagram',
      ),
      TemplatePage(
        'Verification plan',
        'Turn requirements into measurable checks.',
        ['REQUIREMENT CHECKLIST', 'OPEN RISKS & NEXT ITERATION'],
        layout: 'table',
        columns: ['Requirement', 'Test method', 'Expected', 'Observed'],
      ),
    ],
  ),
  CanvasTemplate(
    'med-case',
    'Clinical case study',
    'Medical',
    'Structure an anonymized teaching case, compare differentials, and capture learning questions.',
    Icons.medical_services_outlined,
    [
      TemplatePage(
        'Clinical case study',
        'For study cases: use a case code, not patient identifiers.',
        [
          'PRESENTING PROBLEM & HISTORY',
          'EXAMINATION & RELEVANT FINDINGS',
          'INVESTIGATIONS & INTERPRETATION',
          'LEARNING QUESTIONS & SOURCES',
        ],
      ),
      TemplatePage(
        'Compare differentials',
        'Separate supporting evidence from missing information.',
        ['DIFFERENTIAL COMPARISON', 'KEY TAKEAWAYS & TOPICS TO REVISE'],
        layout: 'table',
        columns: ['Differential', 'Supports', 'Against', 'To investigate'],
      ),
    ],
  ),
  CanvasTemplate(
    'med-anatomy',
    'Anatomy atlas notes',
    'Medical',
    'A drawing-first page for structures and labels, paired with functional relationships.',
    Icons.accessibility_new_outlined,
    [
      TemplatePage(
        'Anatomy atlas notes',
        'Observe the structure. Explain the relationship.',
        [
          'DIAGRAM & LABELS',
          'RELATIONS, SUPPLY & INNERVATION',
          'FUNCTION & CLINICAL CORRELATIONS',
        ],
        layout: 'diagram',
      ),
      TemplatePage(
        'Structure & function',
        'Build a retrieval sheet for your next revision.',
        ['STRUCTURE COMPARISON', 'SELF-TEST QUESTIONS'],
        layout: 'table',
        columns: ['Structure', 'Location', 'Function', 'Key relation'],
      ),
    ],
  ),
  CanvasTemplate(
    'med-pharm',
    'Pharmacology revision',
    'Medical',
    'Organize drug classes, mechanisms, adverse effects, and references into a study matrix.',
    Icons.biotech_outlined,
    [
      TemplatePage(
        'Pharmacology revision',
        'Link the mechanism to the effect.',
        [
          'DRUG CLASS & MECHANISM',
          'INDICATIONS & CONTRAINDICATIONS',
          'ADVERSE EFFECTS & INTERACTIONS',
          'REFERENCE, EDITION & REVIEW DATE',
        ],
      ),
      TemplatePage(
        'Drug-class comparison',
        'Summarize from your course materials and verified references.',
        ['COMPARISON MATRIX', 'RECALL PROMPTS & COMMON CONFUSIONS'],
        layout: 'table',
        columns: ['Drug / class', 'Mechanism', 'Key effects', 'Cautions'],
      ),
    ],
  ),
  CanvasTemplate(
    'ca-audit',
    'Audit working paper',
    'CA',
    'Link objectives, assertions, procedures, evidence, and conclusions in one study pack.',
    Icons.fact_check_outlined,
    [
      TemplatePage(
        'Audit working paper',
        'Paper reference: ______     Prepared / reviewed: ______',
        [
          'OBJECTIVE & ASSERTION',
          'RISK & PLANNED PROCEDURES',
          'EVIDENCE & EXCEPTIONS',
          'CONCLUSION & CROSS-REFERENCES',
        ],
      ),
      TemplatePage(
        'Evidence tracker',
        'Make each conclusion traceable.',
        ['PROCEDURE & EVIDENCE LOG', 'UNRESOLVED ITEMS & REVIEW NOTES'],
        layout: 'table',
        columns: ['Procedure', 'Evidence ref.', 'Finding', 'Conclusion'],
      ),
    ],
  ),
  CanvasTemplate(
    'ca-tax',
    'Tax computation worksheet',
    'CA',
    'A structured calculation sheet with an explicit jurisdiction, assessment year, adjustments, and sources.',
    Icons.calculate_outlined,
    [
      TemplatePage(
        'Tax computation',
        'Jurisdiction: ______   Tax / assessment year: ______',
        [
          'FACTS & APPLICABLE PROVISIONS',
          'INCOME HEADS & ADJUSTMENTS',
          'DEDUCTIONS, CREDITS & COMPUTATION',
          'RECONCILIATION & SOURCE REFERENCES',
        ],
      ),
      TemplatePage(
        'Adjustment schedule',
        'State the year, rule, and reason for every adjustment.',
        ['COMPUTATION SCHEDULE', 'ASSUMPTIONS & ITEMS TO VERIFY'],
        layout: 'table',
        columns: ['Particulars', 'Book amount', 'Adjustment', 'Tax amount'],
      ),
    ],
  ),
  CanvasTemplate(
    'ca-accounts',
    'Accounting practice',
    'CA',
    'Practice journal entries, workings, and reconciliations with a clean debit-credit grid.',
    Icons.account_balance_outlined,
    [
      TemplatePage(
        'Accounting practice',
        'Period: ______   Standard / chapter: ______',
        [
          'FACTS & ACCOUNTING TREATMENT',
          'WORKINGS & ASSUMPTIONS',
          'DISCLOSURES & KEY REASONING',
          'RECONCILIATION CHECK',
        ],
      ),
      TemplatePage(
        'Journal & ledger',
        'Keep narrations short and calculations traceable.',
        ['JOURNAL ENTRIES', 'TOTALS & RECONCILIATION'],
        layout: 'table',
        columns: ['Date', 'Account / narration', 'Debit', 'Credit'],
      ),
    ],
  ),
  CanvasTemplate(
    'fin-analysis',
    'Company analysis canvas',
    'Finance',
    'Bring business drivers, financial quality, assumptions, and valuation questions together.',
    Icons.insights_outlined,
    [
      TemplatePage(
        'Company analysis',
        'Company: ______   Period: ______   Currency: ______',
        [
          'BUSINESS MODEL & KEY DRIVERS',
          'FINANCIAL QUALITY & RATIOS',
          'VALUATION ASSUMPTIONS',
          'RISKS, CATALYSTS & OPEN QUESTIONS',
        ],
      ),
      TemplatePage(
        'Financial comparison',
        'Record definitions and source periods consistently.',
        ['METRIC COMPARISON', 'INTERPRETATION & SOURCE LINKS'],
        layout: 'table',
        columns: ['Metric', 'Current period', 'Prior period', 'Peer / target'],
      ),
    ],
  ),
  CanvasTemplate(
    'fin-valuation',
    'Valuation & scenarios',
    'Finance',
    'Lay out a model, document assumptions, and compare scenarios without hidden calculations.',
    Icons.show_chart_outlined,
    [
      TemplatePage(
        'Valuation & scenarios',
        'Model: ______   Valuation date: ______   Units: ______',
        [
          'METHOD & MODEL STRUCTURE',
          'CORE ASSUMPTIONS',
          'CALCULATIONS & SENSITIVITIES',
          'LIMITATIONS & RECONCILIATION',
        ],
      ),
      TemplatePage(
        'Scenario matrix',
        'Distinguish inputs from calculated outputs.',
        ['SCENARIO COMPARISON', 'WHAT CHANGES THE CONCLUSION?'],
        layout: 'table',
        columns: ['Driver / output', 'Downside', 'Base', 'Upside'],
      ),
    ],
  ),
  CanvasTemplate(
    'fin-budget',
    'Budget & cash-flow plan',
    'Finance',
    'Map inflows, outflows, timing, and variance for a personal or practice business budget.',
    Icons.savings_outlined,
    [
      TemplatePage(
        'Budget & cash flow',
        'Period: ______   Currency: ______   Objective: ______',
        [
          'INFLOWS & OUTFLOWS',
          'TIMING, RESERVES & ASSUMPTIONS',
          'ACTIONS & REVIEW DATE',
        ],
      ),
      TemplatePage(
        'Budget variance',
        'Find the reason behind the difference.',
        ['BUDGET TRACKER', 'VARIANCE EXPLANATIONS & FOLLOW-UP'],
        layout: 'table',
        columns: ['Category', 'Budget', 'Actual', 'Variance'],
      ),
    ],
  ),
  CanvasTemplate(
    'law-brief',
    'Case brief canvas',
    'Law',
    'Capture the citation, material facts, issue, holding, reasoning, and later treatment.',
    Icons.gavel_outlined,
    [
      TemplatePage(
        'Case brief',
        'Case / citation: ______   Court / date: ______',
        [
          'MATERIAL FACTS & PROCEDURAL HISTORY',
          'ISSUE & HOLDING',
          'REASONING, RATIO & OBITER',
          'SIGNIFICANCE & SUBSEQUENT TREATMENT',
        ],
      ),
      TemplatePage(
        'Authority map',
        'Keep each proposition linked to its source.',
        ['AUTHORITIES & PROPOSITIONS', 'COMPARISONS & QUESTIONS'],
        layout: 'table',
        columns: ['Authority', 'Proposition', 'Pinpoint', 'Treatment'],
      ),
    ],
  ),
  CanvasTemplate(
    'law-irac',
    'IRAC answer planner',
    'Law',
    'Build a reasoned answer by separating the issue, rule, application, and conclusion.',
    Icons.balance_outlined,
    [
      TemplatePage(
        'IRAC answer planner',
        'Jurisdiction: ______   Topic / problem: ______',
        [
          'ISSUE: WHAT MUST BE DECIDED?',
          'RULE: PRINCIPLE & AUTHORITY',
          'APPLICATION: FACTS, ARGUMENTS & COUNTERS',
          'CONCLUSION: REASONED OUTCOME',
        ],
      ),
      TemplatePage(
        'Argument comparison',
        'Anticipate the strongest opposing interpretation.',
        ['ARGUMENT MATRIX', 'ANSWER OUTLINE & TIME PLAN'],
        layout: 'table',
        columns: ['Issue', 'For', 'Against', 'Authority'],
      ),
    ],
  ),
  CanvasTemplate(
    'law-statute',
    'Statute study map',
    'Law',
    'Trace the structure of a provision, definitions, exceptions, and linked authorities.',
    Icons.policy_outlined,
    [
      TemplatePage(
        'Statute study map',
        'Act / section: ______   Jurisdiction / version: ______',
        [
          'PROVISION & ELEMENTS',
          'DEFINITIONS & CROSS-REFERENCES',
          'EXCEPTIONS & QUALIFICATIONS',
          'ILLUSTRATIONS, CASES & REVIEW QUESTIONS',
        ],
      ),
      TemplatePage(
        'Provision comparison',
        'Check the applicable version before using a provision.',
        ['SECTION-BY-SECTION NOTES', 'AMENDMENTS & INTERPRETATION NOTES'],
        layout: 'table',
        columns: ['Section', 'Requirement', 'Exception', 'Reference'],
      ),
    ],
  ),
  CanvasTemplate(
    'general-cornell',
    'Cornell study notes',
    'General',
    'A reusable cue, notes, and summary layout with a separate retrieval-practice page.',
    Icons.school_outlined,
    [
      TemplatePage(
        'Cornell study notes',
        'Course: ______   Lecture / chapter: ______',
        [],
        layout: 'cornell',
      ),
      TemplatePage(
        'Recall & reflect',
        'Close the source. Explain it from memory.',
        [
          'RETRIEVAL QUESTIONS',
          'ANSWERS IN MY OWN WORDS',
          'GAPS & NEXT REVIEW',
        ],
      ),
    ],
  ),
  CanvasTemplate(
    'general-exam',
    'Exam revision planner',
    'General',
    'Turn a syllabus into focused practice with an error log and realistic review plan.',
    Icons.event_note_outlined,
    [
      TemplatePage(
        'Exam revision planner',
        'Exam: ______   Date: ______   Target: ______',
        [
          'TOPIC PRIORITIES',
          'PRACTICE & REVIEW SCHEDULE',
          'DISTRACTIONS, CONSTRAINTS & BUFFER',
          'WEEKLY REVIEW & NEXT STEP',
        ],
      ),
      TemplatePage(
        'Practice error log',
        'A mistake becomes useful when you understand its cause.',
        ['PRACTICE REVIEW', 'PATTERNS & NEXT PRACTICE SESSION'],
        layout: 'table',
        columns: [
          'Question / topic',
          'Error type',
          'Correction',
          'Review date',
        ],
      ),
    ],
  ),
  CanvasTemplate(
    'general-project',
    'Project & meeting canvas',
    'General',
    'Capture outcomes, decisions, ownership, and follow-up for any professional project.',
    Icons.work_outline_rounded,
    [
      TemplatePage(
        'Project & meeting canvas',
        'Project: ______   Date: ______   Participants: ______',
        [
          'PURPOSE & DESIRED OUTCOME',
          'DISCUSSION & DECISIONS',
          'RISKS, DEPENDENCIES & QUESTIONS',
          'NEXT STEPS & REVIEW DATE',
        ],
      ),
      TemplatePage(
        'Action tracker',
        'Every action needs a clear owner and next step.',
        ['ACTIONS & OWNERS', 'FOLLOW-UP NOTES'],
        layout: 'table',
        columns: ['Action', 'Owner', 'Due date', 'Status'],
      ),
    ],
  ),
];
