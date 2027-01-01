# The machine: which card is in which slot

Present state of the A7100 of Jens with the modified ZVE, reported by Jens on 2026-12-24 (slot of the AFS corrected on the same day).
Compared with the operating manual of the A7100, p. 67–71 ([a7100-system.md](../../original/docs/a7100-system.md#slots-17)), and the card manuals.

| Slot | Card | Front panel | Pitch of the slot | Operating manual, set-up a1 (graphics) |
|---|---|---|---|---|
| **Rear** (P1 at the bottom) | | | | |
| 7 | ABG K7072 | own | 20.32 mm | ABG |
| 6 | KGS K7070.10 | own | 20.32 mm | KGS |
| 5 | KES K5170.10 | own | 20.32 mm | KES |
| 4 | empty | OPS K3571, normal height, as a blank panel | 20.32 mm | (2nd OPS) |
| 3 | ZVE K2771.10 with the [V30IDE piggyback board](../ide-board/README.md) | own | 20.32 mm | ZVE |
| 2 | [1 MiB SRAM card](../sram/README.md) of Jens | OPS K3571, low version | **15.24 mm** | 1st OPS |
| 1 | ASP K8071 | own | 20.32 mm | (ASP or 3rd OPS) |
| **Front** (P8 at the bottom) | | | | |
| 10 | empty | blank panel | 15.24 mm | AFS |
| 9 | **AFS K5171** | own | 15.24 mm | (AFP) |
| 8 | empty | blank panel | 15.24 mm | – |

[`pics/IMG_20231231_114115_331.jpg`](../pics/IMG_20231231_114115_331.jpg) (file name: 2023-12-31) shows the same front panels in slots 1 to 7, with the narrow OPS panel in slot 2.
The front slots with the AFS in the middle:

![Front slots: blank panel, AFS K5171, blank panel](../pics/front-slots-AFS.jpg)

The [backplane from the rear](../../original/pics/A7100-backplane-rear.jpg) without cards shows the seven connectors X1 on the left and the four connectors X2 (slots 7 to 4) on the right, as in tab. 1.7.-2. Between slots 3 and 2 the distance is
smaller, about 0.75 of the others in the photo; 15.24 / 20.32 is 0.75, too. The [front side](../../original/pics/A7100-backplane-front.jpg) has the three connectors X2 of slots 8 to 10. (The photos are older, the date in `DSC*` is not reliable.)

## Check against the documents

The set-up is **a1** of the manual, with the SRAM card in the place of the 1st OPS. One difference: the AFS is in slot 9 instead of 10. Nothing in it speaks against the exchange of the EPROMs.

- **Low panel in slot 2: correct.** Slot 2 is the only rear slot with a pitch of 15.24 mm (tab. 1.7.-2). The OPS exists with two front panels for this reason: 20.32 mm (no. 1.56.700595.7/01) and 15.24 mm (no. 1.56.700597.3/01, only for
  the A7100; OPS manual, sections 2.3 and 4). edv-aspekte 1/1987 (table 6) puts the narrow pitch at slot 6, which is wrong: the machine has it at slot 2.
- **Empty slot 4: allowed.** On the system bus only the slots between KES (priority 1) and ZVE (priority 3) must be occupied; the KGS in slot 6 (priority 2) closes this gap. Slot 4 has priority 5. The manual asks for a blank panel in empty slots, for
  cooling and radio interference; the OPS panel does this.
- **AFS in slot 9: differs from the recommendation, but is allowed.** Tab. 1.7.-3 recommends slot 10 and keeps slot 9 for the hard disk controller AFP. Both slots are on secondary bus 2, with priority 2 (slot 10) and 3 (slot 9), behind the KES (1). According to p. 69 cards that
  use interrupts in the KES system must follow the KES without a gap. With slot 10 empty there is a gap in the chain `/IEI`–`/IEO`. This does not concern the AFS: its manual (p. 6) allows every slot with the secondary bus, "without priority (no interrupt request)". The floppies work without errors in the ACT, SCP and MUTOS. So there is no reason to move the card ([more about the AFS](../../front-board/findings.md#afs-k517120)).
- **SRAM card and secondary buses:** slot 2 is on no secondary bus, like slot 3. The card only uses X1.
- **ASP in slot 1: correct**, it is the only place for it in the manual. MUTOS finds it ([results](../rom/v30ide/README.md#results-on-the-machine)). The ROM neither tests nor uses it.
- **Earlier set-up with three OPS cards** (Jens, 2026-12-24): the machine then had the character card ABS K7071 instead of KGS and ABG. The ASP has always been in slot 1. This fits set-up a2 of the manual: ABS in slot 6, OPS in slots 2, 4 and 7 (conclusion, Jens did not name the slots). He used exactly this set-up on 2027-01-01 to test the second ZVE ([photo](../pics/machine-zve-k2771.50-768k-2027-01-01.jpg)).
  With KGS, ABG and the ASP only slots 2 and 4 are left, so two OPS at most. A third one needs slot 1, in place of the ASP (set-up a1 of the manual).
- **Suffix `.10`: the version for the A7100.** K2771.10, K5170.10 and K7070.10 are listed as "only A7100" in the [card table](../../original/docs/a7100-system.md#cards-of-the-a7100-and-the-a7150) of the book "Die Arbeitsplatzcomputer A 7100 und A 7150", and so is the AFS K5171.10. So the cards of this machine are the right ones.
  Open point: a photo of an AFS of Jens from 2013 shows the stamp of a K5171.20, the version that this book gives only for the A7150. According to its manual the .20 replaces the K5171 and can do the same.
  The operating manual p. 67 says that the cards for the A7100 have no suffix, and the front panels show none.
- **V.24 of the ASP:** set to synchronous at the factory; for asynchronous devices a switch on the card must be changed (same book). How the ASP of this machine is set is not known.
