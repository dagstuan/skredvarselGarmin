import { cn } from "../lib/utils";
import { Picture, type PictureSource } from "./Picture";

// The app and the data field on a watch, in assets/watches/<name>.png.
const watches = import.meta.glob<PictureSource>("../assets/watches/*.png", {
  eager: true,
  import: "default",
  query: "?w=405;810&format=avif;webp&as=picture",
});

export type WatchName =
  | "timelines"
  | "swedishAreas"
  | "glance"
  | "problems"
  | "maintext"
  | "mountainWeather"
  | "snowpackHistory"
  | "dataFieldAll"
  | "dataFieldElevation";

type WatchPictureProps = {
  name: WatchName;
  alt?: string;
  priority?: boolean;
  className?: string;
};

// The strap is cropped and fades out, to leave more room for the screen.
export const WatchPicture = ({
  name,
  className,
  ...props
}: WatchPictureProps) => (
  <Picture
    picture={watches[`../assets/watches/${name}.png`]}
    sizes="(min-width: 64rem) 20rem, 50vw"
    className={cn(
      "aspect-7/8 w-full mask-y-from-85% mask-y-to-100% object-cover",
      className,
    )}
    {...props}
  />
);
