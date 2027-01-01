import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../lang/words.dart';
/// Draft legal text. A lawyer has to review it before release; see docs/12_MILESTONES.md.
class LegalDocument {
  const LegalDocument(this.id, this.title, this.version, this.sections);
  final String id, title, version;
  final List<(String, String)> sections;
}

const privacyPolicy = LegalDocument('privacy', 'Privacy policy', '0.1-draft', [
  ('In short', 'LittleRoots keeps everything on your device. We do not collect, receive, sell or share any information about you or your child.'),
  ('What is kept on the device', 'A nickname, a picture you choose, an age group, language and comfort settings; which activities were opened, when, for how long and whether they were repeated; story page positions; pictures the child saves; notes you write; and the versions of these documents you accepted. We do not ask for a surname, birthday, photograph, email address or location.'),
  ('How it is protected', 'The file is encrypted. Its key is kept in the secure storage of your phone or tablet, and the file is left out of cloud backup. Anyone who can unlock your device can open the app.'),
  ('Microphone', 'Off unless you turn it on in Grown-ups. When on, it listens only while the button is held, asks your device to recognise speech without the internet, and stores neither sound nor words.'),
  ('Purchases', 'If you buy the full library, Apple or Google handles the payment under its own policy. The app keeps only which product is active.'),
  ('Sharing', 'Nothing leaves the device unless you export it. You then choose where the file goes.'),
  ('Advertising and analytics', 'There are none, and no advertising identifier is read.'),
  ('Your choices', 'Look at, export or delete a child’s record, or everything, at any time in Grown-ups > Privacy. Removing the app also removes its data.'),
  ('Children', 'LittleRoots is made for children, and a parent or guardian sets it up. Settings, exports and purchases are behind a question for grown-ups.'),
  ('Changes and contact', 'If this policy changes, the app will show the new version before you continue. Publisher: BanianTree. A contact address will be added here before release.'),
]);

const terms = LegalDocument('terms', 'Terms of use', '0.1-draft', [
  ('What LittleRoots is', 'A learning app inspired by Montessori principles. It is not a school, a childcare service, a medical or developmental assessment, or a replacement for physical materials, and it is not certified by any Montessori organisation.'),
  ('Your part', 'You are the child’s parent or guardian, or have that person’s permission. Please stay with children during the real-world ideas as each one describes, check materials for allergies and small parts, and use your own judgement.'),
  ('Using the app', 'You may use it at home with your family. Please do not copy or resell its content.'),
  ('Full library', 'If offered, monthly and yearly plans renew until cancelled in your Apple or Google account; a lifetime purchase is paid once. Prices are shown by the store before you pay.'),
  ('Without promises', 'We work to keep the app correct and safe, but offer it as it is, as far as the law allows. Nothing here removes rights the law gives you.'),
]);

void showDocument(BuildContext context, LegalDocument d) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (c) => Scaffold(appBar: AppBar(title: Text(d.title), leading: BackButton(onPressed: () => c.pop())), body: DocumentView(d))));

class DocumentView extends StatelessWidget {
  const DocumentView(this.d, {super.key});
  final LegalDocument d;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 40), children: [
      Text('Version ${d.version}. Draft awaiting legal review.', style: t.bodySmall),
      for (final (h, b) in d.sections) ...[const SizedBox(height: 18), Semantics(header: true, child: Text(h, style: t.titleMedium)), const SizedBox(height: 4), Text(b, style: t.bodyLarge)],
    ]);
  }
}
