const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const request = require('supertest');
const { BlockBlobClient } = require('@azure/storage-blob');

// Fake settings, so the tests never contact a real storage account
process.env.AZURE_STORAGE_ACCOUNT_NAME = 'testaccount';
process.env.AZURE_STORAGE_ACCOUNT_KEY = Buffer.from('not-a-real-key').toString('base64');
process.env.AZURE_CONTAINER_NAME = 'testcontainer';

describe('FileVault', () => {
    const originalDir = process.cwd();
    const originalUpload = BlockBlobClient.prototype.uploadFile;
    const originalDelete = BlockBlobClient.prototype.deleteIfExists;
    const originalConsoleError = console.error;
    let tempDir;
    let app;

    before(() => {
        // Keep the files that the app writes in a temporary folder
        tempDir = fs.mkdtempSync(path.join(os.tmpdir(), 'filevault-'));
        process.env.DATA_DIR = path.join(tempDir, 'data');
        process.env.APP_VERSION = 'test-version';
        app = require('../index');
    });

    beforeEach(() => {
        BlockBlobClient.prototype.uploadFile = async () => ({});
        BlockBlobClient.prototype.deleteIfExists = async () => ({});
        console.error = () => {};
    });

    afterEach(() => {
        BlockBlobClient.prototype.uploadFile = originalUpload;
        BlockBlobClient.prototype.deleteIfExists = originalDelete;
        console.error = originalConsoleError;
    });

    after(() => {
        process.chdir(originalDir);
        fs.rmSync(tempDir, { recursive: true, force: true });
    });

    const upload = (name) =>
        request(app).post('/upload').field('note', name).attach('file', Buffer.from('hello'), 'hello.txt');

    it('serves the home page', async () => {
        await request(app).get('/').expect(200).expect('Content-Type', /html/);
    });

    it('says which version is running', async () => {
        await request(app).get('/').expect('X-App-Version', 'test-version');
    });

    it('reports metrics, including failed requests', async () => {
        BlockBlobClient.prototype.uploadFile = async () => { throw new Error('Azure is down'); };
        await upload('My file').expect(500);

        const { text } = await request(app).get('/metrics').expect(200);
        assert.match(text, /process_resident_memory_bytes \d+/);
        assert.match(text, /http_request_duration_seconds_count\{method="POST",route="\/upload",status="500"\} 1/);
    });

    it('starts with no files', async () => {
        await request(app).get('/files').expect(200, []);
    });

    it('rejects an upload with no name', async () => {
        await request(app).post('/upload').attach('file', Buffer.from('hello'), 'hello.txt').expect(400);
    });

    it('rejects an upload with no file', async () => {
        await request(app).post('/upload').field('note', 'My file').expect(400);
    });

    it('uploads, lists and deletes a file', async () => {
        await upload('My file').expect(200);

        const listed = await request(app).get('/files').expect(200);
        assert.strictEqual(listed.body.length, 1);
        assert.strictEqual(listed.body[0].name, 'My file');

        await request(app).delete(`/files/${listed.body[0].key}`).expect(200);
        await request(app).get('/files').expect(200, []);
        assert.ok(fs.existsSync(path.join(tempDir, 'data', 'filesData.json')));
    });

    it('returns 500 when Azure rejects an upload', async () => {
        BlockBlobClient.prototype.uploadFile = async () => { throw new Error('Azure is down'); };
        await upload('My file').expect(500);
        await request(app).get('/files').expect(200, []);
    });

    it('returns 500 when Azure rejects a delete', async () => {
        await upload('My file').expect(200);
        const { body } = await request(app).get('/files');

        BlockBlobClient.prototype.deleteIfExists = async () => { throw new Error('Azure is down'); };
        await request(app).delete(`/files/${body[0].key}`).expect(500);
    });

    it('will not delete a file that is not on the list', async () => {
        let askedAzure = false;
        BlockBlobClient.prototype.deleteIfExists = async () => { askedAzure = true; };
        await request(app).delete('/files/unknown').expect(404);
        assert.strictEqual(askedAzure, false);
    });

    it('rejects a file over 10 MB', async () => {
        await request(app).post('/upload').field('note', 'Big')
            .attach('file', Buffer.alloc(10 * 1024 * 1024 + 1), 'big.bin').expect(413);
    });

    it('removes the temporary copy when an upload fails', async () => {
        const uploads = path.join(tempDir, 'data', 'uploads');
        BlockBlobClient.prototype.uploadFile = async () => { throw new Error('Azure is down'); };
        await upload('My file').expect(500);
        assert.deepStrictEqual(fs.readdirSync(uploads), []);
    });

    it('keeps the content policy on pages that do not exist', async () => {
        await request(app).get('/nothing-here').expect(404).expect('Content-Security-Policy', /form-action 'self'/);
    });

    it('sends security headers', async () => {
        const { headers } = await request(app).get('/').expect(200);
        assert.match(headers['content-security-policy'], /default-src 'self'/);
        assert.strictEqual(headers['x-content-type-options'], 'nosniff');
        assert.strictEqual(headers['x-powered-by'], undefined);
    });
});
