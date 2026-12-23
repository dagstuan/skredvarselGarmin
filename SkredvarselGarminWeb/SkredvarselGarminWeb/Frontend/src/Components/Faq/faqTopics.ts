// The questions, in the order they are shown.
export const faqTopics = [
  "installApp",
  "detailSymbols",
  "paymentMethods",
  "compatibleWatches",
  "whyNotMyWatch",
  "weirdLayout",
  "sources",
  "updateFrequency",
  "internetConnection",
  "beaconInterference",
  "whyPaid",
  "sourceCode",
  "vippsLogin",
  "bugReport",
  "contact",
] as const;

export type FaqTopic = (typeof faqTopics)[number];

// A question's id on the page, to link to it: /faq#vippslogin.
export const getFaqId = (topic: FaqTopic) => topic.toLowerCase();
