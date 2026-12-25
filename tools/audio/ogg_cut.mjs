// Ends an Ogg Vorbis file at an exact sample, without decoding it. VLC leaves out a bit of the end and writes the place in the
// sound (the granule position of each page) only roughly; a loop would then click or stumble. Here every page gets its exact
// place, counted from the blocks in it, the packets after the end are left out, and the last page says where the sound ends
// (Vorbis I specification, appendix A.2: it trims the last packet).

const HEADERS = 3;      // the first three packets are no sound

/** The check sum of an Ogg page: CRC-32 with the polynomial 04C11DB7, from 0, not reflected. */
function crc(bytes) {
  let c = 0;
  for (const b of bytes) {
    c ^= b << 24;
    for (let i = 0; i < 8; i++) c = c & 0x80000000 ? (c << 1) ^ 0x04c11db7 : c << 1;
  }
  return c >>> 0;
}

/** Samples in a file: the granule position of its last page. */
export function samplesOf(ogg) {
  return Number(ogg.readBigInt64LE(ogg.lastIndexOf('OggS') + 6));
}

export function cutAt(ogg, samples) {
  const out = [];
  let blocks = [];        // samples in a short and in a long block
  let packets = 0;        // finished so far
  let done = 0;           // samples they give
  let before = 0;         // the block before: each one is laid half over the next
  let first = null;       // the first byte of the packet that goes on
  for (let at = 0; at < ogg.length && done < samples;) {
    const segments = ogg[at + 26];
    const data = at + 27 + segments;
    let end = data;
    let used = 0;
    let whole = 0;        // packets that end on this page
    while (used < segments && done < samples) {
      const size = ogg[at + 27 + used++];
      first ??= ogg[end];
      if (packets === 0) blocks = [2 ** (ogg[end + 28] & 15), 2 ** (ogg[end + 28] >> 4)];
      end += size;
      if (size === 255) continue;
      whole += 1;
      packets += 1;
      if (packets > HEADERS) {
        const block = blocks[(first >> 1) & 1];      // libvorbis has two modes: 0 short, 1 long
        if (before) done += (before + block) / 4;
        before = block;
      }
      first = null;
    }
    const page = Buffer.concat([ogg.subarray(at, at + 27 + used), ogg.subarray(data, end)]);
    page[26] = used;
    if (done >= samples) page[5] |= 4;      // the last page
    page.writeBigInt64LE(BigInt(whole ? Math.min(done, samples) : -1), 6);
    page.writeUInt32LE(0, 22);
    page.writeUInt32LE(crc(page), 22);
    out.push(page);
    at = data + ogg.subarray(at + 27, data).reduce((a, b) => a + b, 0);
  }
  if (done < samples) throw new Error(`the file has only ${done} samples, ${samples} wanted`);
  return Buffer.concat(out);
}
