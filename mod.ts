export class Resource {
  ping(): void {}

  async [Symbol.asyncDispose](): Promise<void> {}
}
