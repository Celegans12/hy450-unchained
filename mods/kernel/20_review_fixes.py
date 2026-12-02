import sys
p = sys.argv[1]
s = open(p).read()
NL = "\\n"

def R(a, b):
    global s
    assert a in s, a[:60]
    s = s.replace(a, b)

# 1: accept exactly what the vendor's kstrtoul(buf, 10) accepts (no strim)
R("	if (kstrtoul(strim(tmp), 10, v) || *v > INT_MAX)",
  "	/* same acceptance as the vendor's kstrtoul(buf, 10): no strim */\n"
  "	if (kstrtoul(tmp, 10, v) || *v > INT_MAX)")
# 2: publish o_* before the swaps
R("	WRITE_ONCE(ca[1].store, fx_fan2p_store);",
  "	smp_wmb();	/* o_* visible before any fx_* can run */\n"
  "	WRITE_ONCE(ca[1].store, fx_fan2p_store);")
# 4: aggregate records
R("""	unsigned int cmd;	/* ioctl cmd */
	unsigned long pgoff, len;""",
  """	unsigned int cmd;	/* ioctl cmd */
	unsigned long pg_min, pg_max, len_max;	/* mmap: range seen */""")
R("""		if (r->t == t && r->op == op && r->cmd == cmd && r->pgoff == pgoff &&
		    r->len == len && r->denied == denied && uid_eq(r->uid, uid) &&
		    !strcmp(r->comm, comm)) {
			r->hits++;
			goto out;
		}""",
  """		if (r->t == t && r->op == op && r->cmd == cmd &&
		    r->denied == denied && uid_eq(r->uid, uid) &&
		    !strcmp(r->comm, comm)) {
			r->hits++;
			if (pgoff < r->pg_min)
				r->pg_min = pgoff;
			if (pgoff > r->pg_max)
				r->pg_max = pgoff;
			if (len > r->len_max)
				r->len_max = len;
			goto out;
		}""")
R("		r->t = t; r->op = op; r->cmd = cmd; r->pgoff = pgoff; r->len = len;",
  "		r->t = t; r->op = op; r->cmd = cmd;\n"
  "		r->pg_min = r->pg_max = pgoff; r->len_max = len;")
R('	seq_puts(s, "# dev op cmd/pgoff len uid comm hits [DENIED]' + NL + '");',
  '	seq_puts(s, "# <dev> ioctl <cmd> <uid> <comm> <hits>' + NL + '");\n'
  '	seq_puts(s, "# <dev> mmap <pgoff_min>-<pgoff_max> <max_len> <uid> <comm> <hits> [DENIED]' + NL + '");')
R('			seq_printf(s, "%s ioctl %#x - %u %s %u' + NL + '", gt[r->t].name, r->cmd,',
  '			seq_printf(s, "%s ioctl %#x %u %s %u' + NL + '", gt[r->t].name, r->cmd,')
R('			seq_printf(s, "%s mmap %#lx %#lx %u %s %u%s' + NL + '", gt[r->t].name,\n'
  '				   r->pgoff, r->len, from_kuid(&init_user_ns, r->uid),',
  '			seq_printf(s, "%s mmap %#lx-%#lx %#lx %u %s %u%s' + NL + '", gt[r->t].name,\n'
  '				   r->pg_min, r->pg_max, r->len_max,\n'
  '				   from_kuid(&init_user_ns, r->uid),')
# 5: limits read and written under the same lock
R("""	unsigned long len = vma->vm_end - vma->vm_start;
	bool bad;""",
  """	unsigned long len = vma->vm_end - vma->vm_start, fl;
	bool bad;""")
R("""	g = &gt[t];
	bad = (g->maxlen && len > g->maxlen) ||
	      (g->pg_set && (vma->vm_pgoff < g->pg_lo || vma->vm_pgoff > g->pg_hi));""",
  """	g = &gt[t];
	spin_lock_irqsave(&rec_lock, fl);
	bad = (g->maxlen && len > g->maxlen) ||
	      (g->pg_set && (vma->vm_pgoff < g->pg_lo || vma->vm_pgoff > g->pg_hi));
	spin_unlock_irqrestore(&rec_lock, fl);""")
R("""			if (strcmp(gt[i].name, name))
				continue;
			gt[i].maxlen = a;
			gt[i].pg_set = k == 4;
			gt[i].pg_lo = k == 4 ? lo : 0;
			gt[i].pg_hi = k == 4 ? hi : 0;
			return n;""",
  """			unsigned long fl;

			if (strcmp(gt[i].name, name))
				continue;
			spin_lock_irqsave(&rec_lock, fl);
			gt[i].maxlen = a;
			gt[i].pg_set = k == 4;
			gt[i].pg_lo = k == 4 ? lo : 0;
			gt[i].pg_hi = k == 4 ? hi : 0;
			spin_unlock_irqrestore(&rec_lock, fl);
			return n;""")
open(p, 'w', newline='\n').write(s)
print("ok")
