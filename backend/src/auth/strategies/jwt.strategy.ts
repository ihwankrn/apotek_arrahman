import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PassportStrategy } from '@nestjs/passport';
import { ExtractJwt, Strategy } from 'passport-jwt';
import { resolveJwtSecret } from '../jwt-secret';

@Injectable()
export class JwtStrategy extends PassportStrategy(Strategy) {
  constructor(config: ConfigService) {
    super({
      jwtFromRequest: ExtractJwt.fromAuthHeaderAsBearerToken(),
      ignoreExpiration: false,
      secretOrKey: resolveJwtSecret(
        config.get<string>('JWT_SECRET'),
        config.get<string>('NODE_ENV'),
      ),
    });
  }

  async validate(payload: any) {
    return {
      id: payload.sub,
      username: payload.username,
      roleId: payload.roleId,
      role: payload.role,
    };
  }
}
