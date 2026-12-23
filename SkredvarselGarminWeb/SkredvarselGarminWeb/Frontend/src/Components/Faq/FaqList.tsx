import { useEffect, useState } from "react";
import { useTranslation } from "react-i18next";
import { useLocation } from "react-router";
import {
  Accordion,
  AccordionContent,
  AccordionItem,
  AccordionTrigger,
} from "../ui/accordion";
import { FaqAnswer } from "./FaqAnswer";
import { faqTopics, type FaqTopic, getFaqId } from "./faqTopics";

// Questions and answers, on the FAQ page and on the front page.
export const FaqList = ({
  topics = faqTopics,
}: {
  topics?: readonly FaqTopic[];
}) => {
  const { t } = useTranslation();
  const { hash } = useLocation();
  const [openTopics, setOpenTopics] = useState<FaqTopic[]>([]);

  // Opens the question the link points to. In an effect, since the prerendered
  // page doesn't know the hash.
  useEffect(() => {
    setOpenTopics(faqTopics.filter((topic) => hash === `#${getFaqId(topic)}`));
  }, [hash]);

  return (
    <Accordion multiple value={openTopics} onValueChange={setOpenTopics}>
      {topics.map((topic) => (
        <AccordionItem
          key={topic}
          value={topic}
          id={getFaqId(topic)}
          className="scroll-mt-24"
        >
          <AccordionTrigger>
            {t(($) => $.faq.items[topic].question)}
          </AccordionTrigger>
          <AccordionContent>
            <FaqAnswer topic={topic} />
          </AccordionContent>
        </AccordionItem>
      ))}
    </Accordion>
  );
};
