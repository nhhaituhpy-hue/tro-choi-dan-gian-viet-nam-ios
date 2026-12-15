import Foundation

/// Kho 90 câu rao Lô Tô dân gian vui tươi, thuần Việt, thân thiện gia đình (từ số 1 đến số 90).
enum LTRhymes {
    static let calls: [Int: String] = [
        1: "Một cây làm chẳng nên non — Con số Một!",
        2: "Hai bên sum họp đầu xuân — Con số Hai!",
        3: "Ba cây chụm lại nên hòn núi cao — Con số Ba!",
        4: "Bốn mùa xuân hạ thu đông — Con số Bốn!",
        5: "Năm châu bốn biển sum vầy — Con số Năm!",
        6: "Sáu câu vọng cổ ngọt ngào — Con số Sáu!",
        7: "Bảy sắc cầu vồng rực rỡ — Con số Bảy!",
        8: "Tám hướng an khang thịnh vượng — Con số Tám!",
        9: "Chín rồng uốn lượn trời Nam — Con số Chín!",
        10: "Mười phân vẹn mười tròn đầy — Con số Mười!",
        11: "Đôi đũa song hành bên mâm cơm Tết — Mười Một!",
        12: "Mười hai bến nước trong lành — Mười Hai!",
        13: "Mười ba trăng sáng sân đình — Mười Ba!",
        14: "Mười bốn rộn ràng trống hội — Mười Bốn!",
        15: "Rằm tháng Giêng đèn lồng lung linh — Mười Lăm!",
        16: "Trăng tròn mười sáu vằng vặc — Mười Sáu!",
        17: "Mười bảy bẻ gãy sừng trâu — Mười Bảy!",
        18: "Mười tám đôi mươi xuân thì — Mười Tám!",
        19: "Mười chín hoa đào khoe sắc — Mười Chín!",
        20: "Hai mươi rạng rỡ niềm vui — Hai Mươi!",
        21: "Hai mốt đón lộc đầu năm — Hai Mươi Mốt!",
        22: "Đôi vịt lội ao làng quê — Hai Mươi Hai!",
        23: "Hai mươi ba tiễn ông Táo về trời — Hai Mươi Ba!",
        24: "Hai bốn giờ vui trọn vẹn — Hai Mươi Bốn!",
        25: "Hai lăm bánh chưng xanh mượt — Hai Mươi Lăm!",
        26: "Hai sáu mai vàng nở rộ — Hai Mươi Sáu!",
        27: "Hai bảy gió xuân dịu nhẹ — Hai Mươi Bảy!",
        28: "Hai tám chợ hoa tấp nập — Hai Mươi Tám!",
        29: "Hai chín gói bánh đêm đông — Hai Mươi Chín!",
        30: "Ba mươi giao thừa sum họp — Ba Mươi!",
        31: "Ba mươi mốt nắng mới chan hòa — Ba Mươi Mốt!",
        32: "Ba mươi hai nụ cười rạng rỡ — Ba Mươi Hai!",
        33: "Ba mươi ba rộn ràng tiếng trống — Ba Mươi Ba!",
        34: "Ba mươi tư lồng đèn đỏ thắm — Ba Mươi Tư!",
        35: "Ba mươi lăm bình an phú quý — Ba Mươi Lăm!",
        36: "Ba sáu phố phường rộn rã — Ba Mươi Sáu!",
        37: "Ba bảy hương trầm ấm áp — Ba Mươi Bảy!",
        38: "Ba tám ông Địa cười tươi — Ba Mươi Tám!",
        39: "Ba chín Thần Tài nhỏ ghé thăm — Ba Mươi Chín!",
        40: "Bốn mươi vững chãi an nhiên — Bốn Mươi!",
        41: "Bốn mốt lộc biếc đâm chồi — Bốn Mươi Mốt!",
        42: "Bốn hai tiếng sáo du dương — Bốn Mươi Hai!",
        43: "Bốn ba nắng ấm miền Trung — Bốn Mươi Ba!",
        44: "Bốn mùa bốn hướng bình yên — Bốn Mươi Tư!",
        45: "Bốn lăm trà thơm đón khách — Bốn Mươi Lăm!",
        46: "Bốn sáu câu đối đỏ tươi — Bốn Mươi Sáu!",
        47: "Bốn bảy én liệng trời cao — Bốn Mươi Bảy!",
        48: "Bốn tám gia đình hòa thuận — Bốn Mươi Tám!",
        49: "Bốn chín phúc lộc dồi dào — Bốn Mươi Chín!",
        50: "Năm mươi nửa chặng đường xuân — Năm Mươi!",
        51: "Năm mốt pháo hoa rực sáng — Năm Mươi Mốt!",
        52: "Năm hai tuần lễ vui tươi — Năm Mươi Hai!",
        53: "Năm ba mứt gừng ngọt lịm — Năm Mươi Ba!",
        54: "Năm tư dân tộc anh em — Năm Mươi Tư!",
        55: "Đôi bàn tay vỗ nhịp hoan ca — Năm Mươi Lăm!",
        56: "Năm sáu cây đa bến nước — Năm Mươi Sáu!",
        57: "Năm bảy tiếng cười giòn tan — Năm Mươi Bảy!",
        58: "Năm tám mưa thuận gió hòa — Năm Mươi Tám!",
        59: "Năm chín ấm no hạnh phúc — Năm Mươi Chín!",
        60: "Sáu mươi hoa giáp tròn đầy — Sáu Mươi!",
        61: "Sáu mốt lộc xuân nở hoa — Sáu Mươi Mốt!",
        62: "Sáu hai chiếu cói sân đình — Sáu Mươi Hai!",
        63: "Sáu ba tỉnh thành quê hương — Sáu Mươi Ba!",
        64: "Sáu tư cờ hội tung bay — Sáu Mươi Tư!",
        65: "Sáu lăm câu hò ngọt lịm — Sáu Mươi Lăm!",
        66: "Song lộc gõ cửa đầu nhà — Sáu Mươi Sáu!",
        67: "Sáu bảy nắng vàng trải lối — Sáu Mươi Bảy!",
        68: "Lộc phát đầy nhà ấm êm — Sáu Mươi Tám!",
        69: "Sáu chín thuận buồm xuôi gió — Sáu Mươi Chín!",
        70: "Bảy mươi trọn vẹn nghĩa tình — Bảy Mươi!",
        71: "Bảy mốt tiếng chiêng vang xa — Bảy Mươi Mốt!",
        72: "Bảy hai phép màu vui vẻ — Bảy Mươi Hai!",
        73: "Bảy ba chồi non hé nụ — Bảy Mươi Ba!",
        74: "Bảy tư đèn hoa rực rỡ — Bảy Mươi Tư!",
        75: "Bảy lăm hương sen thanh khiết — Bảy Mươi Lăm!",
        76: "Bảy sáu câu ca quan họ — Bảy Mươi Sáu!",
        77: "Song thất rộn ràng tiếng vỗ tay — Bảy Mươi Bảy!",
        78: "Bảy tám ông Địa lớn cười vang — Bảy Mươi Tám!",
        79: "Thần Tài lớn gõ cửa đầu năm — Bảy Mươi Chín!",
        80: "Tám mươi phúc thọ khang ninh — Tám Mươi!",
        81: "Tám mốt lúa chín vàng đồng — Tám Mươi Mốt!",
        82: "Tám hai điệu múa lân vui — Tám Mươi Hai!",
        83: "Tám ba chúc Tết an lành — Tám Mươi Ba!",
        84: "Tám tư ấm trà đầu xuân — Tám Mươi Tư!",
        85: "Tám lăm trăng rằm tỏa sáng — Tám Mươi Lăm!",
        86: "Phát lộc vẹn toàn cả năm — Tám Mươi Sáu!",
        87: "Tám bảy cánh cò bay lả — Tám Mươi Bảy!",
        88: "Song phát rộn ràng niềm vui — Tám Mươi Tám!",
        89: "Tám chín xuân về muôn nơi — Tám Mươi Chín!",
        90: "Chín mươi tròn trĩnh cuối hàng — Con số Chín Mươi!"
    ]

    /// Trả về câu rao dân gian của số từ 1 đến 90.
    static func call(for number: Int) -> String {
        calls[number] ?? "Con số \(number)!"
    }

    /// Cách đọc rõ ràng, tự nhiên cho `AVSpeechSynthesizer` tiếng Việt (`vi-VN`).
    static func spokenPhrase(for number: Int, includeRhyme: Bool) -> String {
        if includeRhyme, let rhyme = calls[number] {
            return rhyme
        }
        return "Con số \(vietnameseReading(for: number))"
    }

    /// Đọc chuẩn tiếng Việt các số 1...90 (ví dụ: 21 -> "hai mươi mốt", 25 -> "hai mươi lăm").
    static func vietnameseReading(for number: Int) -> String {
        let units = ["không", "một", "hai", "ba", "bốn", "năm", "sáu", "bảy", "tám", "chín"]
        guard number >= 1 && number <= 90 else { return "\(number)" }
        if number < 10 {
            return units[number]
        }
        let tens = number / 10
        let ones = number % 10
        if tens == 1 {
            switch ones {
            case 0: return "mười"
            case 5: return "mười lăm"
            default: return "mười \(units[ones])"
            }
        } else {
            switch ones {
            case 0: return "\(units[tens]) mươi"
            case 1: return "\(units[tens]) mươi mốt"
            case 4: return "\(units[tens]) mươi tư"
            case 5: return "\(units[tens]) mươi lăm"
            default: return "\(units[tens]) mươi \(units[ones])"
            }
        }
    }
}
