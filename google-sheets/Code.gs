/**
 * Ultra POS — استقبال الزبائن من لوحة التحكم في Google Sheet.
 *
 * التركيب (مرة واحدة):
 *  1. أنشئ Google Sheet جديداً ← Extensions (الإضافات) ← Apps Script.
 *  2. احذف ما في المحرر والصق هذا الملف كاملاً، وغيّر SECRET أدناه إلى كلمة سرية من عندك.
 *  3. Deploy (نشر) ← New deployment ← النوع: Web app
 *       Execute as: Me (أنا)      Who has access: Anyone (أي شخص)
 *     ثم Deploy واسمح بالصلاحيات، وانسخ رابط Web app (ينتهي بـ /exec).
 *  4. في لوحة التحكم ← «Google Sheet»: الصق الرابط والكلمة السرية ثم «ربط ومزامنة».
 *
 * كل مزامنة تعيد كتابة الورقة «الزبائن» بكل السجلات (الأحدث أولاً)، فتبقى مطابقة للوحة دائماً.
 */
var SECRET = 'غيّر-هذه-الكلمة';
var SHEET = 'الزبائن';

function doPost(e) {
  var body = JSON.parse(e.postData.contents || '{}');
  if (body.secret !== SECRET) return out({ ok: false, error: 'bad secret' });
  var rows = body.rows || [];
  var ss = SpreadsheetApp.getActiveSpreadsheet();
  var sh = ss.getSheetByName(SHEET) || ss.insertSheet(SHEET);
  var head = ['التاريخ', 'الاسم', 'اللقب', 'الهاتف', 'الولاية', 'نوع المحل', 'الحالة', 'التحميل', 'تحميل البرنامج', 'تحميل التطبيق', 'ملاحظات', 'المصدر'];
  sh.clearContents();
  var data = [head].concat(rows.map(function (r) {
    return [r.date, r.first, r.last, "'" + r.phone, r.wilaya || '', r.business || '', r.status, r.downloads, r.win || '', r.apk || '', r.notes || '', r.source || ''];
  }));
  sh.getRange(1, 1, data.length, head.length).setValues(data);
  sh.getRange(1, 1, 1, head.length).setFontWeight('bold').setBackground('#E0E7FF');
  sh.setFrozenRows(1);
  sh.setRightToLeft(true);
  return out({ ok: true, count: rows.length });
}

function doGet() { return out({ ok: true, app: 'ultrapos-sheet' }); }

function out(o) { return ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON); }
