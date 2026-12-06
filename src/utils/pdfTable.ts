import PDFDocument from 'pdfkit';

export type PdfColumn = { label: string; width?: number };

export type PdfSection = {
  title?: string;
  columns: PdfColumn[];
  rows: Array<Array<string | number | null | undefined>>;
};

export type PdfReportOptions = {
  title: string;
  metaLines?: string[];
  sections: PdfSection[];
  /** landscape (default) or portrait */
  orientation?: 'landscape' | 'portrait';
};

const MARGIN = 30;
const ROW_H = 14;
const HEADER_H = 16;

function cellText(value: unknown): string {
  if (value === null || value === undefined) return '';
  return String(value);
}

function distributeWidths(columns: PdfColumn[], contentWidth: number): number[] {
  const explicit = columns.map((c) => c.width);
  const hasExplicit = explicit.some((w) => typeof w === 'number');
  if (!hasExplicit) {
    const w = contentWidth / Math.max(columns.length, 1);
    return columns.map(() => w);
  }
  let explicitTotal = 0;
  let flexibleCount = 0;
  for (const w of explicit) {
    if (typeof w === 'number') explicitTotal += w;
    else flexibleCount += 1;
  }
  const flexibleWidth = Math.max(30, (contentWidth - explicitTotal) / Math.max(flexibleCount, 1));
  return explicit.map((w) => (typeof w === 'number' ? w : flexibleWidth));
}

/** Renders a multi-section table report and resolves with the PDF buffer. */
export function buildReportPdf(opts: PdfReportOptions): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    try {
      const doc = new PDFDocument({
        margin: MARGIN,
        size: 'A4',
        layout: opts.orientation === 'portrait' ? 'portrait' : 'landscape',
        info: { Title: opts.title, Creator: 'SmartLibrary' },
      });
      const chunks: Buffer[] = [];
      doc.on('data', (c: Buffer) => chunks.push(c));
      doc.on('end', () => resolve(Buffer.concat(chunks)));
      doc.on('error', reject);

      const pageWidth = doc.page.width - MARGIN * 2;
      let y = MARGIN;

      const drawTableHeader = (widths: number[], labels: string[]) => {
        const x0 = MARGIN;
        doc.save();
        doc.rect(x0, y, pageWidth, HEADER_H).fill('#efefef');
        doc.fillColor('#000').fontSize(8).font('Helvetica-Bold');
        let x = x0;
        for (let i = 0; i < labels.length; i++) {
          doc.text(labels[i], x + 3, y + 4, {
            width: widths[i] - 6,
            height: HEADER_H - 6,
            ellipsis: true,
            lineBreak: false,
          });
          x += widths[i];
        }
        doc.restore();
        y += HEADER_H;
      };

      const ensureRoom = (height: number) => {
        if (y + height <= doc.page.height - MARGIN) return;
        doc.addPage();
        y = MARGIN;
      };

      // Title block
      doc.font('Helvetica-Bold').fontSize(16).fillColor('#000').text(opts.title, MARGIN, y);
      y += 22;
      if (opts.metaLines?.length) {
        doc.font('Helvetica').fontSize(9).fillColor('#444');
        for (const line of opts.metaLines) {
          doc.text(line, MARGIN, y, { width: pageWidth, lineBreak: false });
          y += 13;
        }
      }
      y += 6;

      for (const section of opts.sections) {
        if (section.title) {
          ensureRoom(24);
          doc.font('Helvetica-Bold').fontSize(11).fillColor('#000').text(section.title, MARGIN, y);
          y += 18;
        }

        const widths = distributeWidths(section.columns, pageWidth);
        const labels = section.columns.map((c) => c.label);

        ensureRoom(HEADER_H + ROW_H);
        drawTableHeader(widths, labels);

        doc.font('Helvetica').fontSize(7.5).fillColor('#222');
        for (const row of section.rows) {
          ensureRoom(ROW_H);
          let x = MARGIN;
          for (let i = 0; i < widths.length; i++) {
            doc.text(cellText(row[i]), x + 3, y + 3, {
              width: widths[i] - 6,
              height: ROW_H - 4,
              ellipsis: true,
              lineBreak: false,
            });
            x += widths[i];
          }
          y += ROW_H;
          // subtle row separator
          doc
            .moveTo(MARGIN, y)
            .lineTo(MARGIN + pageWidth, y)
            .lineWidth(0.5)
            .strokeColor('#dddddd')
            .stroke();
        }
        y += 12;
      }

      doc.end();
    } catch (err) {
      reject(err);
    }
  });
}
