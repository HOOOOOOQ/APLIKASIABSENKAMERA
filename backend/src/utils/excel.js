'use strict';

const ExcelJS = require('exceljs');

const HEADER_FILL = {
  type: 'pattern',
  pattern: 'solid',
  fgColor: { argb: 'FFEDE7F6' },
};

/**
 * Membuat file .xlsx dari daftar kolom & baris.
 * columns: [{ header, key, width? }]
 */
async function buildWorkbook({ sheetName, columns, rows }) {
  const workbook = new ExcelJS.Workbook();
  workbook.creator = 'SmartAbsen';
  workbook.created = new Date();

  const sheet = workbook.addWorksheet(sheetName);
  sheet.columns = columns.map((column) => ({
    header: column.header,
    key: column.key,
    width: column.width ?? 20,
  }));

  const headerRow = sheet.getRow(1);
  headerRow.font = { bold: true };
  headerRow.fill = HEADER_FILL;
  headerRow.alignment = { vertical: 'middle', horizontal: 'left' };
  headerRow.height = 22;

  for (const row of rows) sheet.addRow(row);

  sheet.autoFilter = {
    from: { row: 1, column: 1 },
    to: { row: 1, column: columns.length },
  };
  sheet.views = [{ state: 'frozen', ySplit: 1 }];

  return workbook.xlsx.writeBuffer();
}

/** Membaca sheet pertama dari buffer .xlsx. */
async function readFirstSheet(buffer) {
  const workbook = new ExcelJS.Workbook();
  await workbook.xlsx.load(buffer);
  const sheet = workbook.worksheets[0];
  if (!sheet) throw new Error('File Excel tidak memiliki sheet');
  return sheet;
}

/**
 * Mengubah sheet menjadi array baris berdasarkan header baris pertama.
 * Mengembalikan [{ rowNumber, data: { headerLowercase: text } }]
 */
function sheetToRows(sheet) {
  const headers = [];
  sheet.getRow(1).eachCell({ includeEmpty: false }, (cell, column) => {
    headers[column] = String(cell.text ?? cell.value ?? '')
      .trim()
      .toLowerCase();
  });

  const rows = [];
  for (let index = 2; index <= sheet.rowCount; index += 1) {
    const row = sheet.getRow(index);
    const data = {};
    let hasValue = false;

    for (const [column, header] of headers.entries()) {
      if (!header) continue;
      const text = String(row.getCell(column).text ?? '').trim();
      if (text) hasValue = true;
      data[header] = text;
    }

    if (hasValue) rows.push({ rowNumber: index, data });
  }
  return rows;
}

module.exports = { buildWorkbook, readFirstSheet, sheetToRows };
