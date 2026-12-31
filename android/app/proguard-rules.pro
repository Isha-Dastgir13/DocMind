# PDFBox-Android uses JP2Android only when its optional JPEG 2000 decoder is present.
# DocMind does not bundle that decoder; suppress only its missing-class diagnostic.
-dontwarn com.gemalto.jp2.JP2Decoder
