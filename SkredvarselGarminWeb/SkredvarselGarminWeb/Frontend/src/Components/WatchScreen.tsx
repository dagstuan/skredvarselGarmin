import { cn } from "../lib/utils";
import { Picture, type PictureSource } from "./Picture";

// Screenshots of the app and the data field, in assets/screens/<name>.png.
const screens = import.meta.glob<PictureSource>("../assets/screens/*.png", {
  eager: true,
  import: "default",
  query: "?w=259;518&format=avif;webp&as=picture",
});

export type ScreenName =
  | "timelines"
  | "swedishAreas"
  | "glance"
  | "problems"
  | "problemsHelp"
  | "maintext"
  | "mountainWeather"
  | "snowpackHistory"
  | "dataFieldAll"
  | "dataFieldElevation";

type WatchScreenProps = {
  name: ScreenName;
  alt?: string;
  priority?: boolean;
  className?: string;
};

// The watch's round display on its own, with a black edge and a thin rim of
// light, without a watch drawn around it.
export const WatchScreen = ({
  name,
  className,
  ...props
}: WatchScreenProps) => (
  <div
    className={cn(
      "aspect-square w-full self-start rounded-full bg-black shadow-xl ring-1 shadow-night-950/30 ring-white/25",
      className,
    )}
  >
    <Picture
      picture={screens[`../assets/screens/${name}.png`]}
      sizes="(min-width: 64rem) 18rem, 50vw"
      className="size-full scale-93 rounded-full"
      {...props}
    />
  </div>
);
