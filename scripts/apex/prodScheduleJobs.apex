// SFESWCSD-85/113: schedule the missing jobs in this org, same names/crons as sandbox
System.schedule('MID_YEAR_REPORT_PDF - June 1', '0 0 0 1 6 ?', new SendEmailNotificationBatch(Utils.MID_YEAR_REPORT_PDF));
System.schedule('ONE_TIME_DONORS_LE - Daily', '0 0 0 * * ?', new SendEmailNotificationBatch(Utils.ONE_TIME_DONORS_LE));
System.schedule('SendEmailHolidaysNotificationBatch Birthday', '0 0 10 * * ?', new SendEmailHolidaysNotificationBatch(true));
System.schedule('SendEmailHolidaysNotificationBatch Holidays', '0 0 10 * * ?', new SendEmailHolidaysNotificationBatch(false));
System.schedule('ClosePledgedFirstRDOppsBatch', '0 0 * * * ?', new ClosePledgedFirstRDOppsBatch());
System.debug('SCHED done');