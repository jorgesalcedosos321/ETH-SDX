// SFESWCSD-85/113: read-only check that scheduled batch queries are valid in this org (builds query locators only, sends nothing)
List<String> keys = new List<String>{Utils.MID_YEAR_REPORT_PDF, Utils.END_OF_YEAR_REPORT_P, Utils.REMINDER_1, Utils.ONE_TIME_DONORS_LE};
for (String k : keys) {
    try {
        new SendEmailNotificationBatch(k).start(null);
        System.debug('QCHK ok ' + k);
    } catch (Exception e) {
        System.debug('QCHK FAIL ' + k + ' : ' + e.getMessage());
    }
}
for (Boolean b : new List<Boolean>{true, false}) {
    try {
        new SendEmailHolidaysNotificationBatch(b).start(null);
        System.debug('QCHK ok Holidays birthday=' + b);
    } catch (Exception e) {
        System.debug('QCHK FAIL Holidays birthday=' + b + ' : ' + e.getMessage());
    }
}
try { new ClosePledgedFirstRDOppsBatch().start(null); System.debug('QCHK ok ClosePledgedFirstRD'); } catch (Exception e) { System.debug('QCHK FAIL ClosePledged : ' + e.getMessage()); }