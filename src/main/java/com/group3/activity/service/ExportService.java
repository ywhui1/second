package com.group3.activity.service;

import com.group3.activity.entity.Activity;
import com.group3.activity.entity.Registration;
import com.group3.activity.mapper.ActivityMapper;
import com.group3.activity.mapper.RegistrationMapper;
import org.apache.poi.ss.usermodel.*;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.springframework.stereotype.Service;

import javax.annotation.Resource;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

/**
 * 报名/签到数据 Excel 导出（Apache POI）。
 * 一个工作簿包含「报名名单」「签到记录」两个工作表，供管理员存档与点名使用。
 */
@Service
public class ExportService {

    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    @Resource
    private RegistrationMapper registrationMapper;
    @Resource
    private ActivityMapper activityMapper;

    public byte[] exportRegistrationWorkbook(Integer activityId) throws IOException {
        Activity activity = activityMapper.selectById(activityId, null);
        String title = activity == null ? ("活动" + activityId) : activity.getTitle();
        List<Registration> list = registrationMapper.selectByActivity(activityId, null);

        try (Workbook wb = new XSSFWorkbook();
             ByteArrayOutputStream out = new ByteArrayOutputStream()) {

            CellStyle headStyle = headStyle(wb);
            CellStyle textStyle = textStyle(wb);

            // ---------- Sheet1 报名名单 ----------
            Sheet sheet = wb.createSheet("报名名单");
            String[] headers = {"报名编号", "姓名", "学号", "登录名", "手机号", "状态",
                    "候补序号", "是否签到", "签到时间", "信用变动", "报名时间", "审核时间", "备注"};
            writeHeader(sheet, headStyle, headers);

            int rowIdx = 1;
            for (Registration r : list) {
                Row row = sheet.createRow(rowIdx++);
                int c = 0;
                setCell(row, c++, r.getId(), textStyle);
                setCell(row, c++, nz(r.getRealName()), textStyle);
                setCell(row, c++, nz(r.getStudentNo()), textStyle);
                setCell(row, c++, nz(r.getUserName()), textStyle);
                setCell(row, c++, nz(r.getPhone()), textStyle);
                setCell(row, c++, statusCn(r.getStatus()), textStyle);
                setCell(row, c++, r.getQueueNo(), textStyle);
                setCell(row, c++, r.getCheckedIn() != null && r.getCheckedIn() == 1 ? "已签到" : "未签到", textStyle);
                setCell(row, c++, time(r.getCheckinTime()), textStyle);
                setCell(row, c++, r.getCreditDelta(), textStyle);
                setCell(row, c++, time(r.getApplyTime()), textStyle);
                setCell(row, c++, time(r.getReviewTime()), textStyle);
                setCell(row, c++, nz(r.getRemark()), textStyle);
            }
            autoWidth(sheet, headers.length);

            // ---------- Sheet2 签到记录 ----------
            Sheet checkinSheet = wb.createSheet("签到记录");
            String[] ciHeaders = {"序号", "姓名", "学号", "登录名", "手机号", "签到时间", "信用变动"};
            writeHeader(checkinSheet, headStyle, ciHeaders);
            int ciRow = 1;
            int seq = 1;
            for (Registration r : list) {
                if (r.getCheckedIn() == null || r.getCheckedIn() != 1) {
                    continue;
                }
                Row row = checkinSheet.createRow(ciRow++);
                int c = 0;
                setCell(row, c++, seq++, textStyle);
                setCell(row, c++, nz(r.getRealName()), textStyle);
                setCell(row, c++, nz(r.getStudentNo()), textStyle);
                setCell(row, c++, nz(r.getUserName()), textStyle);
                setCell(row, c++, nz(r.getPhone()), textStyle);
                setCell(row, c++, time(r.getCheckinTime()), textStyle);
                setCell(row, c++, r.getCreditDelta(), textStyle);
            }
            if (ciRow == 1) {
                Row empty = checkinSheet.createRow(1);
                setCell(empty, 0, "暂无签到记录", textStyle);
            }
            autoWidth(checkinSheet, ciHeaders.length);

            wb.setSheetName(0, "报名名单");
            wb.write(out);
            return out.toByteArray();
        }
    }

    private void writeHeader(Sheet sheet, CellStyle style, String[] headers) {
        Row head = sheet.createRow(0);
        for (int i = 0; i < headers.length; i++) {
            Cell cell = head.createCell(i);
            cell.setCellValue(headers[i]);
            cell.setCellStyle(style);
        }
        sheet.createFreezePane(0, 1);
    }

    private CellStyle headStyle(Workbook wb) {
        CellStyle s = wb.createCellStyle();
        Font f = wb.createFont();
        f.setBold(true);
        f.setColor(IndexedColors.WHITE.getIndex());
        s.setFont(f);
        s.setFillForegroundColor(IndexedColors.ROYAL_BLUE.getIndex());
        s.setFillPattern(FillPatternType.SOLID_FOREGROUND);
        s.setAlignment(HorizontalAlignment.CENTER);
        s.setBorderBottom(BorderStyle.THIN);
        return s;
    }

    private CellStyle textStyle(Workbook wb) {
        CellStyle s = wb.createCellStyle();
        s.setBorderBottom(BorderStyle.HAIR);
        s.setVerticalAlignment(VerticalAlignment.CENTER);
        return s;
    }

    private void autoWidth(Sheet sheet, int cols) {
        for (int i = 0; i < cols; i++) {
            sheet.autoSizeColumn(i);
            int w = sheet.getColumnWidth(i);
            sheet.setColumnWidth(i, Math.min(w + 512, 60 * 256));
        }
    }

    private void setCell(Row row, int col, String value, CellStyle style) {
        Cell cell = row.createCell(col);
        cell.setCellValue(value == null ? "" : value);
        cell.setCellStyle(style);
    }

    private void setCell(Row row, int col, Integer value, CellStyle style) {
        Cell cell = row.createCell(col);
        if (value != null) {
            cell.setCellValue(value);
        }
        cell.setCellStyle(style);
    }

    private String time(LocalDateTime t) {
        return t == null ? "" : t.format(FMT);
    }

    private String nz(String s) {
        return s == null ? "" : s;
    }

    private String statusCn(String s) {
        if (s == null) return "";
        switch (s) {
            case "PENDING": return "待审核";
            case "APPROVED": return "已通过";
            case "WAITLIST": return "候补中";
            case "REJECTED": return "已驳回";
            case "CANCELED": return "已取消";
            default: return s;
        }
    }
}
