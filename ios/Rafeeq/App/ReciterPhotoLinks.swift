import Foundation
import RafeeqCore

extension Reciter {
    /// The reciter's photo on Wikimedia Commons (freely licensed), fetched when first shown
    /// and kept in the caches folder; the others carry a small photo in the app
    /// (Assets: Reciter-<case>).
    var photoURL: URL? {
        let link: String? = switch self {
        case .abdurrahmaansudais: "https://upload.wikimedia.org/wikipedia/commons/thumb/1/18/Abdul-Rahman_Al-Sudais_%28Cropped%2C_2011%29.jpg/500px-Abdul-Rahman_Al-Sudais_%28Cropped%2C_2011%29.jpg"
        case .abdulsamad: "https://upload.wikimedia.org/wikipedia/commons/thumb/b/b9/Abdul_Basit_Abd_us-Samad_in_South_Africa_in_1966_%283%29_%28cropped%29.jpg/500px-Abdul_Basit_Abd_us-Samad_in_South_Africa_in_1966_%283%29_%28cropped%29.jpg"
        case .ahmedajamy: "https://upload.wikimedia.org/wikipedia/commons/thumb/e/e5/Ahmad_bin_Ali_Al-Ajmi.png/500px-Ahmad_bin_Ali_Al-Ajmi.png"
        case .alafasy: "https://upload.wikimedia.org/wikipedia/commons/2/24/%D0%9C%D0%B8%D1%88%D0%B0%D1%80%D0%B8_%D0%A0%D0%B0%D1%88%D0%B8%D0%B4.jpg"
        case .husary: "https://upload.wikimedia.org/wikipedia/commons/thumb/7/70/Hussary.jpg/500px-Hussary.jpg"
        case .husarymujawwad: "https://upload.wikimedia.org/wikipedia/commons/thumb/7/70/Hussary.jpg/500px-Hussary.jpg"
        case .hudhaify: "https://upload.wikimedia.org/wikipedia/commons/d/d7/Huthaify.jpg"
        case .mahermuaiqly: "https://upload.wikimedia.org/wikipedia/commons/9/90/Maher_Al_Mueaqly.png"
        case .saoodshuraym: "https://upload.wikimedia.org/wikipedia/commons/thumb/1/1e/The_IMAM_of_Holy_Mosque_in_Makka_Al_Mukarramah%2C_Saudi_Arabia%2C_Sheikh_Dr._Saud_Bin_Ibrahem_Al_Shuraim_meeting_the_Vice_President%2C_Shri_Mohd._Hamid_Ansari%2C_in_New_Delhi_on_March_03%2C_2012_%28cropped%29.jpg/500px-The_IMAM_of_Holy_Mosque_in_Makka_Al_Mukarramah%2C_Saudi_Arabia%2C_Sheikh_Dr._Saud_Bin_Ibrahem_Al_Shuraim_meeting_the_Vice_President%2C_Shri_Mohd._Hamid_Ansari%2C_in_New_Delhi_on_March_03%2C_2012_%28cropped%29.jpg"
        case .yasserAlDousaryAyahs: "https://upload.wikimedia.org/wikipedia/commons/8/8b/Yasser_Al-Dosari_%28cropped%29.jpg"
        default: nil
        }
        return link.flatMap(URL.init(string:))
    }
}
