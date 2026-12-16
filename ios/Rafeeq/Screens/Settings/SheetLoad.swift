/// A list a sheet fetches: still coming, failed, or here.
enum SheetLoad<Value> {
    case loading
    case failed
    case ready(Value)
}
