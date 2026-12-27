# Verificador de sintaxe Lua 5.1 (com analise de escopo) em Python puro.
# Uso: python luacheck.py arquivo.lua [...]
# Mostra erros de sintaxe e os nomes globais lidos/escritos que nao estao
# na lista de globais conhecidos (para pegar locais usados antes de serem
# declarados e erros de digitacao).
import re
import sys

KEYWORDS = {
    "and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in",
    "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while",
}
OPS3 = {"..."}
OPS2 = {"==", "~=", "<=", ">=", ".."}
OPS1 = set("+-*/%^#<>=(){}[];:,.")


class LuaError(Exception):
    pass


def tokenize(src):
    toks = []
    i, n, line = 0, len(src), 1

    def long_bracket(i):
        # src[i] == '[' ; devolve (nivel, inicio do conteudo) ou None
        j = i + 1
        level = 0
        while j < n and src[j] == "=":
            level += 1
            j += 1
        if j < n and src[j] == "[":
            return level, j + 1
        return None

    while i < n:
        c = src[i]
        if c == "\n":
            line += 1
            i += 1
            continue
        if c in " \t\r\f\v":
            i += 1
            continue
        if src.startswith("--", i):
            i += 2
            if i < n and src[i] == "[":
                lb = long_bracket(i)
                if lb:
                    level, start = lb
                    close = "]" + "=" * level + "]"
                    end = src.find(close, start)
                    if end < 0:
                        raise LuaError("linha %d: comentário longo sem fim" % line)
                    line += src.count("\n", i, end)
                    i = end + len(close)
                    continue
            while i < n and src[i] != "\n":
                i += 1
            continue
        if c == "[":
            lb = long_bracket(i)
            if lb:
                level, start = lb
                close = "]" + "=" * level + "]"
                end = src.find(close, start)
                if end < 0:
                    raise LuaError("linha %d: string longa sem fim" % line)
                toks.append(("string", src[start:end], line))
                line += src.count("\n", i, end)
                i = end + len(close)
                continue
        if c in "\"'":
            q = c
            j = i + 1
            buf = []
            while True:
                if j >= n:
                    raise LuaError("linha %d: string sem fim" % line)
                d = src[j]
                if d == "\n":
                    raise LuaError("linha %d: quebra de linha dentro de string" % line)
                if d == "\\":
                    e = src[j + 1] if j + 1 < n else ""
                    if e == "\n":
                        line += 1
                        j += 2
                        continue
                    if e.isdigit():
                        k = j + 1
                        while k < n and k < j + 4 and src[k].isdigit():
                            k += 1
                        if int(src[j + 1:k]) > 255:
                            raise LuaError("linha %d: escape decimal grande demais" % line)
                        j = k
                        continue
                    if e in "abfnrtv\\\"'":
                        j += 2
                        continue
                    raise LuaError("linha %d: escape inválido \\%s (Lua 5.1)" % (line, e))
                if d == q:
                    break
                buf.append(d)
                j += 1
            toks.append(("string", "".join(buf), line))
            i = j + 1
            continue
        if c.isdigit() or (c == "." and i + 1 < n and src[i + 1].isdigit()):
            m = re.compile(r"0[xX][0-9a-fA-F]+|(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?").match(src, i)
            j = m.end()
            if j < n and (src[j].isalnum() or src[j] == "_"):
                raise LuaError("linha %d: número malformado" % line)
            toks.append(("number", src[i:j], line))
            i = j
            continue
        if c.isalpha() or c == "_":
            j = i + 1
            while j < n and (src[j].isalnum() or src[j] == "_"):
                j += 1
            word = src[i:j]
            toks.append(("kw" if word in KEYWORDS else "name", word, line))
            i = j
            continue
        if src.startswith("...", i):
            toks.append(("op", "...", line))
            i += 3
            continue
        if src[i:i + 2] in OPS2:
            toks.append(("op", src[i:i + 2], line))
            i += 2
            continue
        if c in OPS1:
            toks.append(("op", c, line))
            i += 1
            continue
        raise LuaError("linha %d: caractere inesperado %r" % (line, c))
    toks.append(("eof", "<fim>", line))
    return toks


BINPRI = {
    "or": (1, 1), "and": (2, 2),
    "<": (3, 3), ">": (3, 3), "<=": (3, 3), ">=": (3, 3), "~=": (3, 3), "==": (3, 3),
    "..": (5, 4),  # direita
    "+": (6, 6), "-": (6, 6),
    "*": (7, 7), "/": (7, 7), "%": (7, 7),
    "^": (10, 9),  # direita
}
UNARY_PRI = 8


class Parser:
    def __init__(self, toks):
        self.toks = toks
        self.p = 0
        self.scopes = [set()]
        self.globals_read = {}
        self.globals_write = {}
        self.vararg_stack = [True]
        self.local_unused = []

    # -- tokens
    def peek(self, k=0):
        return self.toks[self.p + k]

    def check(self, kind, value=None):
        t = self.peek()
        if t[0] != kind and not (kind == "op" and t[0] == "op"):
            return False
        if t[0] != kind:
            return False
        return value is None or t[1] == value

    def checkv(self, value):
        t = self.peek()
        return t[0] in ("op", "kw") and t[1] == value

    def next(self):
        t = self.toks[self.p]
        self.p += 1
        return t

    def expect(self, value, what=None):
        t = self.peek()
        if t[0] in ("op", "kw") and t[1] == value:
            return self.next()
        raise LuaError("linha %d: esperava '%s'%s, veio '%s'" % (t[2], value, (" " + what) if what else "", t[1]))

    def expect_name(self):
        t = self.peek()
        if t[0] != "name":
            raise LuaError("linha %d: esperava um nome, veio '%s'" % (t[2], t[1]))
        return self.next()

    # -- escopo
    def declare(self, name):
        self.scopes[-1].add(name)

    def resolve(self, name, line, write=False):
        for s in reversed(self.scopes):
            if name in s:
                return
        target = self.globals_write if write else self.globals_read
        target.setdefault(name, line)

    def open_scope(self):
        self.scopes.append(set())

    def close_scope(self):
        self.scopes.pop()

    # -- gramatica
    def chunk(self):
        self.block()
        if self.peek()[0] != "eof":
            t = self.peek()
            raise LuaError("linha %d: '%s' inesperado" % (t[2], t[1]))

    def block_follow(self):
        t = self.peek()
        return t[0] == "eof" or (t[0] == "kw" and t[1] in ("else", "elseif", "end", "until"))

    def block(self):
        while not self.block_follow():
            if self.checkv("return"):
                self.next()
                if not self.block_follow() and not self.checkv(";"):
                    self.explist()
                if self.checkv(";"):
                    self.next()
                if not self.block_follow():
                    t = self.peek()
                    raise LuaError("linha %d: código depois de return" % t[2])
                return
            if self.checkv("break"):
                self.next()
                if self.checkv(";"):
                    self.next()
                if not self.block_follow():
                    t = self.peek()
                    raise LuaError("linha %d: código depois de break" % t[2])
                return
            self.statement()
            if self.checkv(";"):
                self.next()

    def statement(self):
        t = self.peek()
        if t[0] == "kw":
            k = t[1]
            if k == "if":
                self.next()
                self.expr()
                self.expect("then")
                self.scoped_block()
                while self.checkv("elseif"):
                    self.next()
                    self.expr()
                    self.expect("then")
                    self.scoped_block()
                if self.checkv("else"):
                    self.next()
                    self.scoped_block()
                self.expect("end", "(if da linha %d)" % t[2])
                return
            if k == "while":
                self.next()
                self.expr()
                self.expect("do")
                self.scoped_block()
                self.expect("end", "(while da linha %d)" % t[2])
                return
            if k == "do":
                self.next()
                self.scoped_block()
                self.expect("end", "(do da linha %d)" % t[2])
                return
            if k == "for":
                self.next()
                n1 = self.expect_name()
                if self.checkv("="):
                    self.next()
                    self.expr()
                    self.expect(",")
                    self.expr()
                    if self.checkv(","):
                        self.next()
                        self.expr()
                    self.expect("do")
                    self.open_scope()
                    self.declare(n1[1])
                    self.block()
                    self.close_scope()
                    self.expect("end", "(for da linha %d)" % t[2])
                    return
                names = [n1[1]]
                while self.checkv(","):
                    self.next()
                    names.append(self.expect_name()[1])
                self.expect("in")
                self.explist()
                self.expect("do")
                self.open_scope()
                for nm in names:
                    self.declare(nm)
                self.block()
                self.close_scope()
                self.expect("end", "(for da linha %d)" % t[2])
                return
            if k == "repeat":
                self.next()
                self.open_scope()
                self.block()
                self.expect("until", "(repeat da linha %d)" % t[2])
                self.expr()
                self.close_scope()
                return
            if k == "function":
                self.next()
                n = self.expect_name()
                is_method = False
                first = True
                while self.checkv(".") or self.checkv(":"):
                    sep = self.next()[1]
                    self.expect_name()
                    if sep == ":":
                        is_method = True
                        break
                # nome base: leitura (a.b = ...) ou escrita (function f)
                if self.toks[self.p - 1] is n:
                    self.resolve(n[1], n[2], write=True)
                else:
                    self.resolve(n[1], n[2])
                self.funcbody(is_method, t[2])
                return
            if k == "local":
                self.next()
                if self.checkv("function"):
                    self.next()
                    n = self.expect_name()
                    self.declare(n[1])
                    self.funcbody(False, t[2])
                    return
                names = [self.expect_name()[1]]
                while self.checkv(","):
                    self.next()
                    names.append(self.expect_name()[1])
                if self.checkv("="):
                    self.next()
                    self.explist()
                for nm in names:
                    self.declare(nm)
                return
        # expressao: atribuicao ou chamada
        kind = self.suffixedexp()
        if self.checkv("=") or self.checkv(","):
            if kind not in ("name", "index"):
                raise LuaError("linha %d: não dá para atribuir a isso" % t[2])
            while self.checkv(","):
                self.next()
                k2 = self.suffixedexp(assign=True)
                if k2 not in ("name", "index"):
                    raise LuaError("linha %d: não dá para atribuir a isso" % t[2])
            self.expect("=")
            self.explist()
            return
        if kind != "call":
            raise LuaError("linha %d: expressão solta (faltou '=' ou é chamada?)" % t[2])

    def scoped_block(self):
        self.open_scope()
        self.block()
        self.close_scope()

    def funcbody(self, is_method, line):
        self.expect("(")
        self.open_scope()
        if is_method:
            self.declare("self")
        vararg = False
        if not self.checkv(")"):
            while True:
                if self.checkv("..."):
                    self.next()
                    vararg = True
                    break
                self.declare(self.expect_name()[1])
                if not self.checkv(","):
                    break
                self.next()
        self.expect(")")
        self.vararg_stack.append(vararg)
        self.block()
        self.vararg_stack.pop()
        self.close_scope()
        self.expect("end", "(function da linha %d)" % line)

    def explist(self):
        self.expr()
        while self.checkv(","):
            self.next()
            self.expr()

    def primaryexp(self, assign=False):
        t = self.peek()
        if t[0] == "name":
            self.next()
            # a escrita so vale se o nome nao tiver sufixo; decide no chamador
            self._last_name = t
            return "name"
        if self.checkv("("):
            self.next()
            self.expr()
            self.expect(")")
            return "paren"
        raise LuaError("linha %d: símbolo inesperado '%s'" % (t[2], t[1]))

    def suffixedexp(self, assign=False):
        start = self.p
        kind = self.primaryexp()
        base = self.toks[start] if kind == "name" else None
        suffixes = 0
        while True:
            if self.checkv("."):
                self.next()
                self.expect_name()
                kind = "index"
            elif self.checkv("["):
                self.next()
                self.expr()
                self.expect("]")
                kind = "index"
            elif self.checkv(":"):
                self.next()
                self.expect_name()
                self.callargs()
                kind = "call"
            elif self.checkv("(") or self.checkv("{") or self.peek()[0] == "string":
                # (Lua 5.1: "(" numa linha nova e ambiguo, o compilador recusa)
                if self.checkv("(") and self.peek()[2] != self.toks[self.p - 1][2]:
                    raise LuaError("linha %d: chamada ambígua ('(' começa a linha)" % self.peek()[2])
                self.callargs()
                kind = "call"
            else:
                break
            suffixes += 1
        if base is not None:
            write = suffixes == 0 and (self.checkv("=") or self.checkv(",")) and self._stmt_start(start)
            self.resolve(base[1], base[2], write=write)
        return kind

    def _stmt_start(self, start):
        # a expressao comeca um comando (atribuicao) - aproximacao: o token
        # anterior nao faz parte de uma expressao
        if start == 0:
            return True
        prev = self.toks[start - 1]
        if prev[0] == "op" and prev[1] in (",",):
            return True
        if prev[0] in ("name", "number", "string") or (prev[0] == "op" and prev[1] in (")", "]", "}")):
            return True
        if prev[0] == "kw" and prev[1] in ("do", "then", "else", "end", "break", "true", "false", "nil", "repeat"):
            return True
        if prev[0] == "op" and prev[1] == ";":
            return True
        return False

    def callargs(self):
        t = self.peek()
        if t[0] == "string":
            self.next()
            return
        if self.checkv("{"):
            self.table()
            return
        self.expect("(")
        if not self.checkv(")"):
            self.explist()
        self.expect(")")

    def table(self):
        self.expect("{")
        while not self.checkv("}"):
            if self.checkv("["):
                self.next()
                self.expr()
                self.expect("]")
                self.expect("=")
                self.expr()
            elif self.peek()[0] == "name" and self.peek(1)[0] == "op" and self.peek(1)[1] == "=":
                self.next()
                self.next()
                self.expr()
            else:
                self.expr()
            if self.checkv(",") or self.checkv(";"):
                self.next()
            else:
                break
        self.expect("}")

    def simpleexp(self):
        t = self.peek()
        if t[0] in ("number", "string"):
            self.next()
            return
        if t[0] == "kw" and t[1] in ("nil", "true", "false"):
            self.next()
            return
        if self.checkv("..."):
            if not self.vararg_stack[-1]:
                raise LuaError("linha %d: '...' fora de função com '...'" % t[2])
            self.next()
            return
        if self.checkv("{"):
            self.table()
            return
        if t[0] == "kw" and t[1] == "function":
            self.next()
            self.funcbody(False, t[2])
            return
        self.suffixedexp()

    def expr(self, limit=0):
        t = self.peek()
        if (t[0] == "kw" and t[1] == "not") or (t[0] == "op" and t[1] in ("-", "#")):
            self.next()
            self.expr(UNARY_PRI)
        else:
            self.simpleexp()
        while True:
            t = self.peek()
            op = t[1] if t[0] in ("op", "kw") else None
            if op not in BINPRI or BINPRI[op][0] <= limit:
                break
            self.next()
            self.expr(BINPRI[op][1])


KNOWN = set("""
_G _VERSION assert collectgarbage error getfenv getmetatable ipairs load loadstring next pairs pcall print
rawequal rawget rawset select setfenv setmetatable tonumber tostring type unpack xpcall
string table math coroutine os bit debug
format strsplit strjoin strtrim strlower strupper strlen strsub strfind strmatch gsub tinsert tremove wipe
date time difftime debugprofilestop debugstack debuglocals geterrorhandler seterrorhandler securecall
issecretvalue issecret hooksecurefunc
CreateFrame UIParent GameTooltip GameTooltip_SetDefaultAnchor UISpecialFrames WorldMapFrame Minimap
C_Timer C_Map C_Item C_Spell C_AuctionHouse C_TradeSkillUI C_TooltipInfo C_Minimap C_AddOns C_MerchantFrame
TooltipDataProcessor Enum BackdropTemplateMixin ITEM_QUALITY_COLORS BreakUpLargeNumbers
GetTime GetLocale GetRealmName UnitName UnitGUID UnitLevel UnitFactionGroup UnitExists UnitIsDead UnitCreatureType
UnitClassification UnitCanAttack UnitIsPlayer InCombatLockdown IsModifiedClick ChatEdit_InsertLink
GetItemInfo GetItemIcon GetItemCount GetNumLootItems GetLootSlotLink GetLootSlotInfo GetLootSourceInfo
GetMerchantNumItems GetMerchantItemID GetMerchantItemInfo GetMerchantItemLink
GetProfessions GetProfessionInfo GetNumSkillLines GetSkillLineInfo
OpenWorldMap ToggleWorldMap IsIndoors GetMinimapShape GetPlayerFacing GetCursorPosition CreateVector2D
LibStub IsAddOnLoaded GetAddOnMetadata ReloadUI SlashCmdList SLASH_CLAD1 SLASH_CLAD2 UNIT_SKINNABLE_LEATHER
WOW_PROJECT_ID WOW_PROJECT_CAMELOT GetBuildInfo
""".split())


def check(path):
    src = open(path, encoding="utf-8").read()
    if src.startswith("﻿"):
        src = src[1:]
    try:
        toks = tokenize(src)
        p = Parser(toks)
        p.scopes[0].update({"..."})
        p.chunk()
    except LuaError as e:
        return "ERRO de sintaxe: %s" % e, {}, {}
    gr = {k: v for k, v in p.globals_read.items() if k not in KNOWN}
    gw = {k: v for k, v in p.globals_write.items() if k not in KNOWN}
    return None, gr, gw


if __name__ == "__main__":
    bad = 0
    for path in sys.argv[1:]:
        err, gr, gw = check(path)
        name = path.replace("\\", "/").split("/AddOns/")[-1]
        if err:
            bad += 1
            print("%s: %s" % (name, err))
            continue
        extra = ""
        if gr:
            extra += "  lê globais: " + ", ".join("%s(l.%d)" % kv for kv in sorted(gr.items(), key=lambda kv: kv[1]))
        if gw:
            extra += "  escreve globais: " + ", ".join("%s(l.%d)" % kv for kv in sorted(gw.items(), key=lambda kv: kv[1]))
        print("%s: ok%s" % (name, extra))
    sys.exit(1 if bad else 0)
