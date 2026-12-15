"""Isi template JEISBI dengan naskah Markdown sederhana.

Pakai: python build.py naskah_id.md id out.docx
Format naskah: @kunci nilai (metadata), "# " bab bernomor, "## " subbab,
"!fig path|keterangan", "!tab keterangan" + baris "|a|b|", "!eq ...|(1)", "!ref [n] ...".
Dalam teks: *miring*, *w*_i (subskrip), `kode`.
"""
import copy, os, re, sys, zipfile
from lxml import etree
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
TEMPLATE = os.path.join(HERE, '..', '..', 'Template Journal JEISBI.docx')
NS = {
    'w': 'http://schemas.openxmlformats.org/wordprocessingml/2006/main',
    'm': 'http://schemas.openxmlformats.org/officeDocument/2006/math',
    'r': 'http://schemas.openxmlformats.org/officeDocument/2006/relationships',
    'wp': 'http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing',
    'a': 'http://schemas.openxmlformats.org/drawingml/2006/main',
    'pic': 'http://schemas.openxmlformats.org/drawingml/2006/picture',
}
W = '{%s}' % NS['w']
TEXT_W = 9026  # lebar teks (dxa): A4 11906 - margin 2 x 1440 di template
LABELS = {
    'id': dict(info='Info Artikel:', corr='Penulis Korespondensi', hist='Riwayat artikel:',
               dates=['Diterima: –', 'Direvisi: –', 'Disetujui: –'], placeholder='Tangkapan layar menyusul'),
    'en': dict(info='Article Info:', corr='Corresponding Author', hist='Article history:',
               dates=['Received: –', 'Revised: –', 'Accepted: –'], placeholder='Screenshots to be added'),
}
UNNUMBERED = {'UCAPAN TERIMA KASIH', 'DAFTAR PUSTAKA', 'ACKNOWLEDGEMENTS', 'ACKNOWLEDGMENTS', 'REFERENCES'}


def parse(path):
    meta, blocks, tab = {}, [], None
    for line in open(path, encoding='utf8').read().splitlines():
        if tab is not None and line.startswith('|'):
            tab['rows'].append([c.strip() for c in line.strip('|').split('|')])
            continue
        tab = None
        if not line.strip():
            continue
        if line.startswith('@'):
            k, _, v = line[1:].partition(' ')
            meta[k] = v
        elif line.startswith('## '):
            blocks.append(('h2', line[3:]))
        elif line.startswith('# '):
            blocks.append(('h1', line[2:]))
        elif line.startswith('!fig '):
            blocks.append(('fig',) + tuple(line[5:].split('|', 1)))
        elif line.startswith('!tab '):
            tab = {'cap': line[5:], 'rows': []}
            blocks.append(('tab', tab))
        elif line.startswith('!eq '):
            blocks.append(('eq', line[4:].split('|')[-1]))
        elif line.startswith('!ref '):
            m = re.match(r'!ref (\[\d+\]) (.*)', line)
            blocks.append(('ref', m.group(1), m.group(2)))
        else:
            blocks.append(('p', line))
    return meta, blocks


def base_rpr(proto):
    r = proto.find('.//' + W + 'r/' + W + 'rPr')
    if r is None:
        r = proto.find(W + 'pPr/' + W + 'rPr')
    r = copy.deepcopy(r) if r is not None else etree.Element(W + 'rPr')
    r.tag = W + 'rPr'
    for t in ('b', 'i', 'vertAlign', 'u', 'color'):
        for e in r.findall(W + t):
            r.remove(e)
    return r


def set_flag(rpr, tag, val=None):
    e = etree.SubElement(rpr, W + tag)
    if val is not None:
        e.set(W + 'val', val)


def run(rpr, text, italic=False, bold=False, sub=False, mono=False):
    r = etree.Element(W + 'r')
    p = copy.deepcopy(rpr)
    if bold: set_flag(p, 'b', '1')
    if italic: set_flag(p, 'i', '1')
    if sub: set_flag(p, 'vertAlign', 'subscript')
    if mono:
        f = p.find(W + 'rFonts')
        for k in ('ascii', 'hAnsi', 'cs', 'eastAsia'):
            f.set(W + k, 'Courier New')
    r.append(p)
    if text == '\t':
        etree.SubElement(r, W + 'tab')
    else:
        t = etree.SubElement(r, W + 't')
        t.text = text
        t.set('{http://www.w3.org/XML/1998/namespace}space', 'preserve')
    return r


def keep_next(p):
    ppr = p.find(W + 'pPr')
    for e in ppr.findall(W + 'keepNext'):
        ppr.remove(e)
    e = etree.Element(W + 'keepNext'); e.set(W + 'val', '1'); ppr.insert(0, e)


def inline(rpr, text, bold=False):
    text = re.sub(r'"([^"]*)"', '\u201c\\1\u201d', text)
    out = []
    for tok in re.split(r'(\*[^*]+\*|_i\b|`[^`]+`)', text):
        if not tok:
            continue
        if tok.startswith('*'):
            out.append(run(rpr, tok[1:-1], italic=True, bold=bold))
        elif tok == '_i':
            out.append(run(rpr, 'i', italic=True, sub=True, bold=bold))
        elif tok.startswith('`'):
            out.append(run(rpr, tok[1:-1], mono=True, bold=bold))
        else:
            out.append(run(rpr, tok, bold=bold))
    return out


def para(proto, text, lead_tab=False, bold=False):
    p = copy.deepcopy(proto)
    rpr = base_rpr(proto)
    for e in list(p):
        if e.tag != W + 'pPr':
            p.remove(e)
    if lead_tab:
        p.append(run(rpr, '\t'))
    for r in inline(rpr, text, bold):
        p.append(r)
    return p


def set_text(p, text):
    """Ganti isi paragraf yang sudah ada, pertahankan format run pertama."""
    rpr = base_rpr(p)
    for e in list(p):
        if e.tag != W + 'pPr':
            p.remove(e)
    for r in inline(rpr, text):
        p.append(r)


def cell_borders(tc, top, bottom):
    b = tc.find(W + 'tcPr/' + W + 'tcBorders')
    for e in list(b):
        b.remove(e)
    for side, on in (('top', top), ('bottom', bottom)):
        if on:
            e = etree.SubElement(b, W + side)
            for k, v in (('color', '000000'), ('space', '0'), ('sz', '12'), ('val', 'single')):
                e.set(W + k, v)


def table(proto_tbl, rows):
    t = copy.deepcopy(proto_tbl)
    proto_tr = t.find(W + 'tr')
    proto_tc = proto_tr.find(W + 'tc')
    for tr in t.findall(W + 'tr'):
        t.remove(tr)
    n = len(rows[0])
    lens = [max(len(r[i]) for r in rows) for i in range(n)]
    weights = [min(max(l, 12), 45) for l in lens]
    widths = [int(TEXT_W * w / sum(weights)) for w in weights]
    t.find(W + 'tblPr/' + W + 'tblW').set(W + 'w', str(sum(widths)))
    grid = t.find(W + 'tblGrid')
    for e in list(grid):
        grid.remove(e)
    for w_ in widths:
        etree.SubElement(grid, W + 'gridCol').set(W + 'w', str(w_))
    for ri, row in enumerate(rows):
        tr = copy.deepcopy(proto_tr)
        for tc in tr.findall(W + 'tc'):
            tr.remove(tc)
        for ci, txt in enumerate(row):
            tc = copy.deepcopy(proto_tc)
            tcpr = tc.find(W + 'tcPr')
            tcw = tcpr.find(W + 'tcW')
            if tcw is None:
                tcw = etree.Element(W + 'tcW')
                tcpr.insert(0, tcw)
            tcw.set(W + 'w', str(widths[ci])); tcw.set(W + 'type', 'dxa')
            cell_borders(tc, top=ri == 0, bottom=ri in (0, len(rows) - 1))
            p = tc.find(W + 'p')
            p.find(W + 'pPr/' + W + 'jc').set(W + 'val', 'center' if ri == 0 else 'left')
            ind = p.find(W + 'pPr/' + W + 'ind')
            ind.set(W + 'left', '0')
            sp = p.find(W + 'pPr/' + W + 'spacing'); sp.set(W + 'before', '20'); sp.set(W + 'after', '20')
            set_text(p, txt)
            if ri < len(rows) - 1:
                keep_next(p)  # tabel tidak terpotong antarhalaman
            if ri == 0:
                for rp in p.findall(W + 'r/' + W + 'rPr'):
                    set_flag(rp, 'b', '1')
            tr.append(tc)
        t.append(tr)
    return t


def equation(proto):
    p = copy.deepcopy(proto)
    for e in list(p):
        if e.tag != W + 'pPr':
            p.remove(e)
    ppr = p.find(W + 'pPr')
    tabs = ppr.find(W + 'tabs')
    for e in list(tabs):
        tabs.remove(e)
    for val, pos in (('center', TEXT_W // 2), ('right', TEXT_W)):
        e = etree.SubElement(tabs, W + 'tab'); e.set(W + 'val', val); e.set(W + 'leader', 'none'); e.set(W + 'pos', str(pos))
    ind = ppr.find(W + 'ind'); ind.set(W + 'left', '0'); ind.set(W + 'firstLine', '0')
    rpr = base_rpr(proto)
    m = NS['m']
    omml = f'''<m:oMath xmlns:m="{m}" xmlns:w="{NS['w']}"><m:r><m:t>S=100×</m:t></m:r><m:d><m:e><m:r><m:t>1−</m:t></m:r>
<m:nary><m:naryPr><m:chr m:val="∏"/><m:limLoc m:val="undOvr"/><m:supHide m:val="1"/></m:naryPr><m:sub><m:r><m:t>i</m:t></m:r></m:sub><m:sup/>
<m:e><m:d><m:e><m:r><m:t>1−</m:t></m:r><m:sSub><m:e><m:r><m:t>w</m:t></m:r></m:e><m:sub><m:r><m:t>i</m:t></m:r></m:sub></m:sSub>
<m:sSub><m:e><m:r><m:t>c</m:t></m:r></m:e><m:sub><m:r><m:t>i</m:t></m:r></m:sub></m:sSub></m:e></m:d></m:e></m:nary></m:e></m:d></m:oMath>'''
    p.append(run(rpr, '\t'))
    p.append(etree.fromstring(omml.replace('\n', '')))
    return p


def placeholder_png(path, text):
    img = Image.new('RGB', (2400, 1300), 'white')
    d = ImageDraw.Draw(img)
    d.rectangle([10, 10, 2389, 1289], outline='black', width=6)
    d.text((1200, 650), f'[{text}]', font=ImageFont.truetype('C:/Windows/Fonts/times.ttf', 90), fill='black', anchor='mm')
    img.save(path, dpi=(300, 300))


def main(src, lang, out):
    meta, blocks = parse(src)
    L = LABELS[lang]
    z = zipfile.ZipFile(TEMPLATE)
    files = {n: z.read(n) for n in z.namelist() if not n.endswith('/')}
    doc = etree.fromstring(files['word/document.xml'])
    rels = etree.fromstring(files['word/_rels/document.xml.rels'])
    body = doc.find(W + 'body')
    B = list(body)
    proto = dict(title=B[2], blank=B[16], author=B[5], aff=B[6], email=B[7], abshead=B[11], abs=B[12],
                 kw=B[14], info=B[15], h1=B[17], h1plain=B[46], body=B[18], fig=B[27], cap=B[28], h2=B[29],
                 eq=B[31], tabcap=B[34], tbl=B[35], ref=B[52])
    sect = B[-1]
    for e in B:
        body.remove(e)
    add = body.append
    blank = lambda: add(copy.deepcopy(proto['blank']))

    add(copy.deepcopy(B[0])); add(copy.deepcopy(B[1]))
    add(para(proto['title'], meta['title'], bold=True)); blank()
    add(para(proto['author'], meta['author'], bold=True))
    add(para(proto['aff'], meta['affiliation']))
    em = copy.deepcopy(proto['email'])
    hl = em.find(W + 'hyperlink')
    for e in list(em):
        if e.tag != W + 'pPr' and e is not hl:
            em.remove(e)
    set_text(hl, meta['email'])
    for r in hl.findall(W + 'r/' + W + 'rPr'):
        set_flag(r, 'i', '1'); set_flag(r, 'color', '467886'); set_flag(r, 'u', 'single')
    add(em)
    for rel in rels:
        if rel.get('Id') == hl.get('{%s}id' % NS['r']):
            rel.set('Target', 'mailto:' + meta['email'])
    blank()
    add(para(proto['abshead'], meta['abstract_label'], bold=True))
    add(para(proto['abs'], meta['abstract'])); blank()
    kw = para(proto['kw'], meta['keyword_label'] + ': ', bold=True)
    for r in inline(base_rpr(proto['kw']), meta['keywords']):
        kw.append(r)
    add(kw)
    info = copy.deepcopy(proto['info'])
    cells = [tc for tr in info.findall(W + 'tr') for tc in tr.findall(W + 'tc')]
    texts = [[L['info']], [L['corr']], [L['hist']] + L['dates'], [meta['author'], meta['affiliation'], meta['email']]]
    for tc, tx in zip(cells, texts):
        for p, s in zip(tc.findall(W + 'p'), tx):
            set_text(p, s)
    add(info); blank()

    media, fig_n = [], 0
    first_h1 = True
    for b in blocks:
        kind = b[0]
        if kind == 'h1':
            if not first_h1:
                blank()
            first_h1 = False
            h = para(proto['h1plain'] if b[1] in UNNUMBERED else proto['h1'], b[1], bold=True); keep_next(h); add(h)
        elif kind == 'h2':
            h = para(proto['h2'], b[1], bold=True); keep_next(h); add(h)
        elif kind == 'p':
            add(para(proto['body'], b[1], lead_tab=True))
        elif kind == 'eq':
            p = equation(proto['eq'])
            p.append(run(base_rpr(proto['eq']), '\t'))
            p.append(run(base_rpr(proto['eq']), b[1]))
            add(p)
        elif kind == 'fig':
            fig_n += 1
            path = os.path.join(HERE, b[1])
            if not os.path.exists(path):
                path = os.path.join(HERE, 'img', f'_placeholder_{lang}.png')
                placeholder_png(path, L['placeholder'])
            name = f'fig{fig_n}.png'
            media.append((name, path))
            rid = f'rIdFig{fig_n}'
            rel = etree.SubElement(rels, '{http://schemas.openxmlformats.org/package/2006/relationships}Relationship')
            rel.set('Id', rid); rel.set('Type', 'http://schemas.openxmlformats.org/officeDocument/2006/relationships/image')
            rel.set('Target', 'media/' + name)
            w_px, h_px = Image.open(path).size
            cx = TEXT_W * 635 * 9 // 10  # EMU, 90% lebar teks
            cy = cx * h_px // w_px
            if cy > 3060000:  # tinggi maks. 8,5 cm
                cx, cy = cx * 3060000 // cy, 3060000
            f = copy.deepcopy(proto['fig'])
            for e in f.iter('{%s}extent' % NS['wp'], '{%s}ext' % NS['a']):
                e.set('cx', str(cx)); e.set('cy', str(cy))
            for sr in f.iter('{%s}srcRect' % NS['a']):
                for k in list(sr.attrib): del sr.attrib[k]
            f.find('.//{%s}blip' % NS['a']).set('{%s}embed' % NS['r'], rid)
            dp = f.find('.//{%s}docPr' % NS['wp']); dp.set('id', str(100 + fig_n)); dp.set('descr', b[2]); dp.set('name', name)
            keep_next(f); add(f)
            add(para(proto['cap'], b[2]))
        elif kind == 'tab':
            cap = para(proto['tabcap'], b[1]['cap']); keep_next(cap); add(cap)
            add(table(proto['tbl'], b[1]['rows'])); blank()
        elif kind == 'ref':
            p = para(proto['ref'], b[2])
            p.find(W + 'pPr/' + W + 'jc').set(W + 'val', 'left')
            rpr = base_rpr(proto['ref'])
            p.insert(1, run(rpr, '\t')); p.insert(1, run(rpr, b[1]))
            add(p)
    add(sect)

    files['word/document.xml'] = etree.tostring(doc, xml_declaration=True, encoding='UTF-8', standalone=True)
    files['word/_rels/document.xml.rels'] = etree.tostring(rels, xml_declaration=True, encoding='UTF-8', standalone=True)
    for name, path in media:
        files['word/media/' + name] = open(path, 'rb').read()
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as zo:
        for n, data in files.items():
            zo.writestr(n, data)
    print('ok', out, len(blocks), 'blok,', fig_n, 'gambar')


if __name__ == '__main__':
    main(*sys.argv[1:4])
