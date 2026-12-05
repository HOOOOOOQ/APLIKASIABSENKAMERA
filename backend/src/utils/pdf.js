'use strict';

const PDFDocument = require('pdfkit');

const ROW_HEIGHT = 18;
const HEADER_COLOR = '#EDE7F6';
const BORDER_COLOR = '#BDBDBD';

/**
 * Membuat PDF tabel sederhana (A4 landscape).
 * columns: [{ header, key, width }] — width relatif, diskalakan ke lebar halaman.
 */
function buildTablePdf({ title, subtitle, summary, columns, rows, footer }) {
  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({
      size: 'A4',
      layout: 'landscape',
      margin: 36,
      bufferPages: true,
      info: { Title: title, Author: 'SmartAbsen' },
    });

    const chunks = [];
    doc.on('data', (chunk) => chunks.push(chunk));
    doc.on('end', () => resolve(Buffer.concat(chunks)));
    doc.on('error', reject);

    const startX = doc.page.margins.left;
    const contentWidth = doc.page.width - doc.page.margins.left - doc.page.margins.right;
    const totalWidth = columns.reduce((sum, column) => sum + column.width, 0);
    const widths = columns.map((column) => (column.width / totalWidth) * contentWidth);
    let y = doc.page.margins.top;

    const drawRow = (cells, isHeader) => {
      if (y + ROW_HEIGHT > doc.page.height - doc.page.margins.bottom) {
        doc.addPage();
        y = doc.page.margins.top;
        drawRow(
          columns.map((column) => column.header),
          true,
        );
      }

      let x = startX;
      doc.font(isHeader ? 'Helvetica-Bold' : 'Helvetica').fontSize(8);

      cells.forEach((cell, index) => {
        const width = widths[index];
        if (isHeader) {
          doc.rect(x, y, width, ROW_HEIGHT).fillAndStroke(HEADER_COLOR, '#9E9E9E');
          doc.fillColor('#000000');
        } else {
          doc.rect(x, y, width, ROW_HEIGHT).stroke(BORDER_COLOR);
        }
        doc.text(String(cell ?? ''), x + 4, y + 5, {
          width: width - 8,
          lineBreak: false,
          ellipsis: true,
        });
        x += width;
      });
      y += ROW_HEIGHT;
    };

    // Judul & ringkasan.
    doc.font('Helvetica-Bold').fontSize(16).fillColor('#000000');
    doc.text(title, startX, y, { width: contentWidth });
    y = doc.y + 4;

    doc.font('Helvetica').fontSize(10).fillColor('#444444');
    if (subtitle) {
      doc.text(subtitle, startX, y, { width: contentWidth });
      y = doc.y + 4;
    }
    if (summary) {
      doc.fontSize(9).fillColor('#222222');
      doc.text(summary, startX, y, { width: contentWidth });
      y = doc.y + 8;
    }
    doc.fillColor('#000000');

    drawRow(
      columns.map((column) => column.header),
      true,
    );
    for (const row of rows) {
      drawRow(
        columns.map((column) => row[column.key] ?? ''),
        false,
      );
    }

    if (footer) {
      doc.font('Helvetica').fontSize(8).fillColor('#666666');
      doc.text(footer, startX, y + 10, { width: contentWidth, lineBreak: false });
    }

    // Nomor halaman (di area margin bawah, tanpa memicu page break).
    const range = doc.bufferedPageRange();
    for (let index = 0; index < range.count; index += 1) {
      doc.switchToPage(range.start + index);
      const bottom = doc.page.margins.bottom;
      doc.page.margins.bottom = 0;
      doc
        .font('Helvetica')
        .fontSize(8)
        .fillColor('#666666')
        .text(
          `Halaman ${index + 1} dari ${range.count}`,
          doc.page.width - doc.page.margins.right - 140,
          doc.page.height - 24,
          { width: 140, align: 'right', lineBreak: false },
        );
      doc.page.margins.bottom = bottom;
    }

    doc.end();
  });
}

module.exports = { buildTablePdf };
