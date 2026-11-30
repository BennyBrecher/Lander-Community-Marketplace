// The one "seed" recipe the whole app uses: a number made from an id, so a drawn look can seem random and still
// never change. Listings (a picture's paper and shape) and businesses (a card's tilt, paper and tape) both use it;
// it lives in core/ so neither feature has to import the other to get it.

/// FNV-1a, 32-bit: a well-known hash. A hash turns any text into a number that looks random but is always the
/// same for the same text. It starts from a fixed number, and for each byte of the text it mixes the byte in
/// (XOR, written `^`) and multiplies by a fixed prime, keeping the lowest 32 bits.
///
/// The multiplication is done in two halves so the numbers stay small enough to be exact on the web too, where
/// Dart's whole numbers are stored the way JavaScript stores them and lose accuracy past 2 to the power 53. (A
/// plain `hash * prime` reaches about 2 to the power 56, so the web would get a different number than the phone.)
int fnv1a32(String text) {
  const int prime = 0x01000193;
  int hash = 0x811C9DC5;
  for (final int byte in text.codeUnits) {
    hash = (hash ^ (byte & 0xFF)) & 0xFFFFFFFF;
    final int low = hash & 0xFFFF;
    final int high = hash >> 16;
    hash = (low * prime + ((high * prime) & 0xFFFF) * 0x10000) & 0xFFFFFFFF;
  }
  return hash;
}
