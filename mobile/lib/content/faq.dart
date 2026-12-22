/// Help content for the Questions screen. Plain copy, not demo data. From the website's
/// src/content/faq.ts, with the steps worded for the app (tabs and menu, not pages).
library;

class FaqItem {
  const FaqItem(this.question, this.answer);

  final String question;

  /// One string per paragraph.
  final List<String> answer;
}

class FaqGroup {
  const FaqGroup(this.title, this.items);

  final String title;
  final List<FaqItem> items;
}

const faq = [
  FaqGroup('Renting', [
    FaqItem('What happens when I send an inquiry?', [
      'The owner gets your message, the room you picked, your move-in date and how many people will stay. They also '
          'see your renter profile: your occupation, school or workplace and budget.',
      'A chat with the owner opens at the same time, so you can ask questions while they decide. You’ll get a '
          'notification when they accept or decline.',
    ]),
    FaqItem('Do I pay through StayNear?', [
      'No. StayNear helps you find a place and talk to the owner. Deposits and rent are agreed directly with the owner.',
      'Never send money before you have seen the place and met the owner or caretaker.',
    ]),
    FaqItem('What is a bedspace?', [
      'You rent one bed in a shared room, and the price is per person. Bathrooms and common areas are usually shared. '
          'It is the most affordable option near schools and business districts.',
    ]),
    FaqItem('How do saved places work?', [
      'Tap the heart on any listing to save it. You’ll find it in the Saved tab, and you’ll get a notification if a '
          'full place opens a room again.',
    ]),
  ]),
  FaqGroup('Verification and safety', [
    FaqItem('What does “Verified” mean?', [
      'A verified listing means our team checked the owner’s ID and proof that they own or manage the property. It '
          'doesn’t mean we inspected the rooms, so always visit before you pay.',
    ]),
    FaqItem('How do I report a listing?', [
      'Open the listing and choose “Report this listing” near the bottom. Tell us what went wrong. Our team reviews '
          'every report, and listings with confirmed problems are taken down.',
    ]),
    FaqItem('What are signs of a rental scam?', [
      'The owner asks for a reservation fee before any visit, refuses to meet, pushes you to pay through a stranger’s '
          'account, or the price is far below others nearby. Report it and stop replying.',
    ]),
  ]),
  FaqGroup('Listing a place', [
    FaqItem('How do I list my place?', [
      'Create an account, then choose “List your property” in the menu to turn on the owner tools. Add your property, '
          'its rooms, photos, prices and house rules, then send it for review. Most listings are reviewed within a day.',
    ]),
    FaqItem('Can I track which rooms are taken?', [
      'Yes. Each room has its own price, capacity and status. When you mark a room as available again, renters who '
          'saved your place are told about it.',
    ]),
    FaqItem('How do I get the verified badge?', [
      'In the owner tools, open Verification from the menu. Add a photo of a government ID and a document that shows '
          'you own or manage the property, such as a tax declaration or a lease authority.',
    ]),
  ]),
];
