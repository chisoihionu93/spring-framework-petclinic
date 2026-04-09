/*
 * Copyright 2002-2024 the original author or authors.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
package org.springframework.samples.petclinic;

import org.springframework.security.web.context.AbstractSecurityWebApplicationInitializer;

/**
 * Registers Spring Security's {@code DelegatingFilterProxy} as a servlet filter.
 * <p>
 * Extending {@link AbstractSecurityWebApplicationInitializer} without a constructor argument
 * auto-detects the existing Spring root application context (created by
 * {@link PetclinicInitializer}) and hooks the security filter chain into it.
 * The security beans themselves are declared in {@code spring/security-config.xml}.
 * </p>
 */
public class SecurityWebApplicationInitializer extends AbstractSecurityWebApplicationInitializer {
    // No configuration needed here — security beans are declared in security-config.xml
    // and loaded by PetclinicInitializer via the root application context.
}
