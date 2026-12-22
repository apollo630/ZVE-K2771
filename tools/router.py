"""Orthogonal wire router for schematic pages.

Works on a grid of 1.27 mm. A net is a set of terminals; the router looks for short trees with few bends and few crossings.
Wires of different nets may cross at right angles, but never share a grid edge, a corner or a pin. After a first pass every net is
removed and routed again several times, so that early nets make room for later ones.
"""
import heapq

DX, DY = (1, 0, -1, 0), (0, 1, 0, -1)
STEP, BEND, CROSS, NEAR1, NEAR2 = 10, 45, 35, 14, 0


class Router:
    def __init__(self, w, h):
        self.w, self.h, n = w, h, w * h
        self.block = bytearray(n)          # symbol bodies
        self.soft = [0] * n                # extra cost (texts, neighbourhood of symbols)
        self.hor, self.ver = [0] * n, [0] * n  # net id that passes horizontally / vertically
        self.node = [0] * n                # net id with a corner, junction, pin or end here
        self.pin = {}                      # terminals: node -> net id (fixed)
        self.edges = {}                    # net id -> set of edges (a, b), a < b
        self.fixed = {}                    # like edges, but never routed again

    def n(self, x, y):
        return y * self.w + x

    # ---- set-up
    def add_block(self, x0, y0, x1, y1):
        for y in range(max(0, y0), min(self.h, y1 + 1)):
            for x in range(max(0, x0), min(self.w, x1 + 1)):
                self.block[self.n(x, y)] = 1

    def add_soft(self, x0, y0, x1, y1, cost):
        for y in range(max(0, int(y0)), min(self.h, int(y1) + 1)):
            for x in range(max(0, int(x0)), min(self.w, int(x1) + 1)):
                i = self.n(x, y)
                self.soft[i] = max(self.soft[i], cost)

    def add_pin(self, x, y, net):
        i = self.n(x, y)
        if self.pin.get(i, net) != net:
            raise ValueError("two nets at (%d, %d): %s and %s" % (x, y, self.pin[i], net))
        self.pin[i] = net
        self.node[i] = net

    def add_fixed(self, x0, y0, x1, y1, net):
        """A wire that is drawn as given."""
        es = self.fixed.setdefault(net, set())
        dx, dy = (x1 > x0) - (x1 < x0), (y1 > y0) - (y1 < y0)
        x, y = x0, y0
        while (x, y) != (x1, y1):
            a, b = self.n(x, y), self.n(x + dx, y + dy)
            es.add((min(a, b), max(a, b)))
            x, y = x + dx, y + dy
        self.mark(net)

    # ---- occupancy
    def mark(self, net):
        deg = {}
        for a, b in self.all_edges(net):
            t = self.hor if b - a == 1 else self.ver
            t[a] = t[b] = net
            deg.setdefault(a, []).append(b - a == 1)
            deg.setdefault(b, []).append(b - a == 1)
        for i, d in deg.items():
            if len(d) != 2 or d[0] != d[1]:
                self.node[i] = net

    def all_edges(self, net):
        return self.edges.get(net, set()) | self.fixed.get(net, set())

    def unmark(self, net):
        for a, b in self.all_edges(net):
            for i in (a, b):
                if self.hor[i] == net:
                    self.hor[i] = 0
                if self.ver[i] == net:
                    self.ver[i] = 0
                if self.node[i] == net and self.pin.get(i) != net:
                    self.node[i] = 0
        self.edges[net] = set()
        self.mark(net)

    # ---- search
    def search(self, net, tree, targets):
        """Cheapest path from any node of the tree to any target."""
        w, hor, ver, node, block, soft = self.w, self.hor, self.ver, self.node, self.block, self.soft
        off = (1, w, -1, -w)
        tx = [(t % w, t // w) for t in targets]

        def hx(i):
            x, y = i % w, i // w
            return STEP * min(abs(x - a) + abs(y - b) for a, b in tx)
        best, came, heap = {}, {}, []
        for i in tree:
            if (hor[i] and hor[i] != net) or (ver[i] and ver[i] != net):
                continue
            for d in range(4):
                best[(i, d)] = 0
                heap.append((hx(i), 0, i, d))
        heapq.heapify(heap)
        while heap:
            f, g, i, d = heapq.heappop(heap)
            if best.get((i, d), 1 << 60) < g:
                continue
            if i in targets:
                path = [i]
                k = (i, d)
                while k in came:
                    k = came[k]
                    path.append(k[0])
                return g, path[::-1]
            foreign = (hor[i] and hor[i] != net) or (ver[i] and ver[i] != net)
            for d2 in range(4):
                if d2 == (d + 2) % 4 and g:
                    continue
                if d2 != d and foreign:
                    continue
                j = i + off[d2]
                if j < 0 or j >= w * self.h:
                    continue
                if block[j] or (node[j] and node[j] != net):
                    continue
                same, other = (hor, ver) if d2 in (0, 2) else (ver, hor)
                if same[j] and same[j] != net:
                    continue
                c = g + STEP + soft[j]
                if d2 != d and g:
                    c += BEND
                if other[j] and other[j] != net:
                    c += CROSS
                side = w if d2 in (0, 2) else 1
                for k, cost in ((side, NEAR1), (-side, NEAR1), (2 * side, NEAR2), (-2 * side, NEAR2)):
                    q = j + k
                    if 0 <= q < len(same) and same[q] and same[q] != net:
                        c += cost
                if c < best.get((j, d2), 1 << 60):
                    best[(j, d2)] = c
                    came[(j, d2)] = (i, d)
                    heapq.heappush(heap, (c + hx(j), c, j, d2))
        return None

    def route(self, net, terms):
        """Connects the terminals; tries several starting points and keeps the cheapest tree. Returns False if there is no way."""
        self.unmark(net)
        terms = list(dict.fromkeys(self.n(*t) for t in terms))
        base = self.fixed.get(net, set())
        best = None
        starts = terms if len(terms) <= 4 else terms[:1] + terms[len(terms) // 2:len(terms) // 2 + 1] + terms[-1:]
        for s in starts:
            total, edges = 0, set()
            tree = {s}
            left = set(terms) - tree
            comp = self.components(base)
            tree, left = self.absorb(tree, left, comp)
            ok = True
            while left:
                r = self.search(net, tree, left | set().union(*[c for c in comp if not c & tree]) if comp else left)
                if r is None:
                    ok = False
                    break
                total += r[0] + 5
                p = r[1]
                for a, b in zip(p, p[1:]):
                    edges.add((min(a, b), max(a, b)))
                deg = {}
                tree |= set(p)
                tree, left = self.absorb(tree, left - set(p), comp)
                for a, b in edges | base:
                    deg[a] = deg.get(a, 0) + 1
                    deg[b] = deg.get(b, 0) + 1
                total += 60 * sum(1 for v in deg.values() if v > 3)
            if ok and (best is None or total < best[0]):
                best = (total, edges)
        if best is None:
            return False
        self.edges[net] = best[1]
        self.mark(net)
        return best[0]

    @staticmethod
    def components(edges):
        comp = []
        for a, b in edges:
            hit = [c for c in comp if a in c or b in c]
            new = {a, b}.union(*hit)
            comp = [c for c in comp if c not in hit] + [new]
        return comp

    @staticmethod
    def absorb(tree, left, comp):
        for c in comp:
            if c & tree:
                tree |= c
        return tree, left - tree

    def route_all(self, nets, passes=5, log=None):
        """nets: {net id: [terminals]}. Returns the nets that could not be routed."""
        def size(t):
            xs, ys = [p[0] for p in t], [p[1] for p in t]
            return max(xs) - min(xs) + max(ys) - min(ys)
        order = sorted(nets, key=lambda k: (size(nets[k]), k))
        failed = set()
        last = None
        for ps in range(passes):
            cost = 0
            for k in order:
                r = self.route(k, nets[k])
                if r is False:
                    failed.add(k)
                else:
                    failed.discard(k)
                    cost += r
            if log:
                log("pass %d: cost %d, failed %s" % (ps + 1, cost, sorted(failed)))
            if failed:  # nets without a way go first in the next pass
                order = [k for k in order if k in failed] + [k for k in order if k not in failed]
                for k in nets:
                    if k not in failed:
                        self.unmark(k)
            elif last is not None and cost >= last - 5:
                break
            last = cost
        return failed

    # ---- result
    def segments(self, net):
        """Straight wire pieces between corners, junctions and pins, and the list of junctions."""
        adj = {}
        for a, b in self.all_edges(net):
            adj.setdefault(a, set()).add(b)
            adj.setdefault(b, set()).add(a)
        stop = {i for i, v in adj.items() if len(v) != 2 or len({abs(i - q) == 1 for q in v}) == 2 or i in self.pin}
        segs = []
        for i in stop:
            for q in adj[i]:
                d = q - i
                j = q
                while j not in stop:
                    j += d
                if i < j:
                    segs.append((i % self.w, i // self.w, j % self.w, j // self.w))
        junc = [(i % self.w, i // self.w) for i, v in adj.items() if len(v) + (1 if i in self.pin and len(v) > 1 else 0) >= 3]
        return segs, junc
