/*
 * Publishing adapters intentionally fail closed until each platform's OAuth and
 * media-upload flow is configured. Never fake a successful publish result.
 * Add one adapter per official API and store encrypted per-client tokens server-side.
 */
const adapters = {
 facebook: async () => { throw new Error('Facebook adapter not configured. Implement Meta Page token, media upload and Graph API publishing.'); },
 instagram: async () => { throw new Error('Instagram adapter not configured. Implement Instagram professional account publishing via Meta Graph API.'); },
 tiktok: async () => { throw new Error('TikTok adapter not configured. Implement Content Posting API OAuth, creator-info and upload/direct-post flow.'); },
 youtube: async () => { throw new Error('YouTube adapter not configured. Implement Google OAuth and resumable YouTube Data API video upload.'); },
 x: async () => { throw new Error('X adapter not configured. Implement X OAuth 2.0 and media/post endpoints for the selected API tier.'); },
 linkedin: async () => { throw new Error('LinkedIn adapter not configured. Implement LinkedIn OAuth and Posts API with approved permissions.'); }
};
export async function publishToPlatform(platform,post,env){
 const adapter=adapters[platform];if(!adapter)throw new Error(`Unsupported platform: ${platform}`);
 return adapter(post,env);
}
