///|
/// This package is the only FFI layer. Generated TypeScript types do
/// not constrain plain JavaScript at runtime. Validate before any state
/// changes or numeric conversions. Opaque handles belong to the adapter.
extern "js" fn int32(n : Int32) -> Bool =
  #| n => Number.isInteger(n) && n >= -2147483648 && n <= 2147483647

///|
extern "js" fn integral(n : Double) -> Bool =
  #| n => Number.isSafeInteger(n)

///|
extern "js" fn flag(b : Bool) -> Bool =
  #| b => typeof b === "boolean"

///|
extern "js" fn binary(b : Bytes) -> Bool =
  #| b => b instanceof Uint8Array

///|
extern "js" fn scalar_text(s : String) -> Bool =
  #| s => typeof s === "string" && (String.prototype.isWellFormed ? s.isWellFormed() : !/[\uD800-\uDFFF]/u.test(s))

///|
extern "js" fn require_value(ok : Bool) -> Unit =
  #| ok => { if (!ok) throw new TypeError("Invalid MoonReflow argument") }
