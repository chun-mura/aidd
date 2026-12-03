<?php

declare(strict_types=1);

namespace Blog\Feed;

/**
 * The JSON the mobile app reads for its home feed. The app decodes "items" as an array of
 * posts and shows them in the order given.
 */
final class FeedBuilder
{
    /** @param list<Post> $posts newest first */
    public function toJson(array $posts): string
    {
        $items = [];
        foreach ($posts as $post) {
            if ($post->draft) {
                continue;
            }
            $items[] = [
                'id' => $post->id,
                'title' => $post->title,
                'published_at' => $post->publishedAt->format(DATE_ATOM),
            ];
        }
        return json_encode(['items' => $items], JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE);
    }
}
